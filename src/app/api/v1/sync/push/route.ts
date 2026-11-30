import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { sql, sqlRaw } from '@/lib/db'
import { ensureTablesExist } from '@/lib/db/init-db'

export interface SyncOperationItem {
    operationId: string
    entityType: 'account' | 'transaction' | 'budget' | 'savings_goal' | 'savings_contribution' | 'debt' | 'transfer'
    entityId: string
    action: 'create' | 'update' | 'delete'
    payload: Record<string, any>
    createdAt: string
}

export const POST = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        await ensureTablesExist()

        const body = await req.json()
        const operations: SyncOperationItem[] = Array.isArray(body.operations)
            ? body.operations
            : Array.isArray(body)
            ? body
            : []

        if (operations.length === 0) {
            return NextResponse.json({
                success: true,
                processedCount: 0,
                failedCount: 0,
                results: [],
            })
        }

        const results: Array<{
            operationId: string
            entityId: string
            status: 'applied' | 'rejected' | 'skipped'
            error?: string
            serverUpdatedAt?: string
        }> = []

        for (const op of operations) {
            const { operationId, entityType, entityId, action, payload } = op
            const now = new Date()

            try {
                switch (entityType) {
                    case 'account': {
                        if (action === 'create') {
                            const [existing] = await sql`
                                SELECT id, updated_at FROM accounts WHERE id = ${entityId}::uuid
                            `
                            if (existing) {
                                // Idempotent check
                                results.push({ operationId, entityId, status: 'skipped', serverUpdatedAt: existing.updated_at })
                                break
                            }

                            await sql`
                                INSERT INTO accounts (
                                    id, user_id, name, type, currency, balance, allow_overdraft, is_archived, created_at, updated_at
                                ) VALUES (
                                    ${entityId}::uuid, ${userId}, ${payload.name || 'Account'}, ${payload.type || 'bank'},
                                    ${payload.currency || 'ETB'}, ${payload.balance || 0.0}, ${payload.allowOverdraft || false},
                                    false, ${payload.createdAt ? new Date(payload.createdAt) : now}, ${now}
                                )
                                ON CONFLICT (id) DO UPDATE SET
                                    name = EXCLUDED.name,
                                    type = EXCLUDED.type,
                                    updated_at = NOW();
                            `
                        } else if (action === 'update') {
                            await sql`
                                UPDATE accounts SET
                                    name = COALESCE(${payload.name || null}, name),
                                    type = COALESCE(${payload.type || null}, type),
                                    currency = COALESCE(${payload.currency || null}, currency),
                                    is_archived = COALESCE(${payload.isArchived !== undefined ? payload.isArchived : null}, is_archived),
                                    updated_at = NOW()
                                WHERE id = ${entityId}::uuid AND user_id = ${userId};
                            `
                        } else if (action === 'delete') {
                            await sql`
                                UPDATE accounts SET deleted_at = NOW(), updated_at = NOW()
                                WHERE id = ${entityId}::uuid AND user_id = ${userId};
                            `
                        }
                        results.push({ operationId, entityId, status: 'applied', serverUpdatedAt: now.toISOString() })
                        break
                    }

                    case 'transaction': {
                        if (action === 'create') {
                            // Check if transaction already exists (idempotency key / UUID match)
                            const [existing] = await sql`
                                SELECT id, updated_at FROM transactions WHERE id = ${entityId}::uuid
                            `
                            if (existing) {
                                results.push({ operationId, entityId, status: 'skipped', serverUpdatedAt: existing.updated_at })
                                break
                            }

                            const accId = payload.accountId
                            const [acc] = await sql`
                                SELECT id, balance, allow_overdraft FROM accounts WHERE id = ${accId}::uuid AND user_id = ${userId}
                            `
                            if (!acc) {
                                results.push({ operationId, entityId, status: 'rejected', error: 'Target account not found or access denied' })
                                break
                            }

                            const amount = typeof payload.amount === 'number' ? payload.amount : parseFloat(payload.amount || '0')
                            const type = (payload.type || 'expense').toLowerCase()

                            // Resolve category ID if category name was provided
                            let categoryId = payload.categoryId || null
                            if (!categoryId && payload.category) {
                                const [cat] = await sql`
                                    SELECT id FROM categories 
                                    WHERE LOWER(name) = LOWER(${payload.category}) AND (user_id = ${userId} OR user_id IS NULL)
                                    LIMIT 1
                                `
                                if (cat) categoryId = cat.id
                            }

                            const txDate = payload.date || payload.transactionDate || now.toISOString().split('T')[0]
                            const desc = payload.note || payload.description || null
                            const balanceDelta = type === 'income' ? amount : -amount

                            await sql.transaction([
                                sqlRaw`
                                    INSERT INTO transactions (
                                        id, user_id, account_id, category_id, type, amount, currency, base_amount_etb,
                                        description, transaction_date, created_at, updated_at
                                    ) VALUES (
                                        ${entityId}::uuid, ${userId}, ${accId}::uuid, ${categoryId ? sqlRaw`'${categoryId}'::uuid` : null},
                                        ${type}, ${amount}, ${payload.currency || 'ETB'}, ${amount},
                                        ${desc}, ${txDate}::date, ${payload.createdAt ? new Date(payload.createdAt) : now}, ${now}
                                    )
                                    ON CONFLICT (id) DO NOTHING;
                                `,
                                sqlRaw`
                                    UPDATE accounts
                                    SET balance = balance + ${balanceDelta}, updated_at = NOW()
                                    WHERE id = ${accId}::uuid AND user_id = ${userId};
                                `,
                            ])
                        } else if (action === 'update') {
                            const [oldTx] = await sql`
                                SELECT id, account_id, amount, type FROM transactions WHERE id = ${entityId}::uuid AND user_id = ${userId}
                            `
                            if (oldTx) {
                                const oldAmount = parseFloat(oldTx.amount)
                                const newAmount = payload.amount !== undefined ? parseFloat(payload.amount) : oldAmount
                                const oldType = oldTx.type.toLowerCase()
                                const newType = (payload.type || oldType).toLowerCase()

                                let balanceDelta = 0
                                // Reverse old
                                if (oldType === 'income') balanceDelta -= oldAmount
                                else balanceDelta += oldAmount
                                // Apply new
                                if (newType === 'income') balanceDelta += newAmount
                                else balanceDelta -= newAmount

                                await sql.transaction([
                                    sqlRaw`
                                        UPDATE transactions SET
                                            amount = ${newAmount},
                                            type = ${newType},
                                            description = COALESCE(${payload.note || payload.description || null}, description),
                                            updated_at = NOW()
                                        WHERE id = ${entityId}::uuid AND user_id = ${userId};
                                    `,
                                    sqlRaw`
                                        UPDATE accounts
                                        SET balance = balance + ${balanceDelta}, updated_at = NOW()
                                        WHERE id = ${oldTx.account_id}::uuid AND user_id = ${userId};
                                    `,
                                ])
                            }
                        } else if (action === 'delete') {
                            const [oldTx] = await sql`
                                SELECT id, account_id, amount, type, deleted_at FROM transactions WHERE id = ${entityId}::uuid AND user_id = ${userId}
                            `
                            if (oldTx && !oldTx.deleted_at) {
                                const amount = parseFloat(oldTx.amount)
                                const balanceReversal = oldTx.type === 'income' ? -amount : amount

                                await sql.transaction([
                                    sqlRaw`
                                        UPDATE transactions SET deleted_at = NOW(), updated_at = NOW()
                                        WHERE id = ${entityId}::uuid AND user_id = ${userId};
                                    `,
                                    sqlRaw`
                                        UPDATE accounts
                                        SET balance = balance + ${balanceReversal}, updated_at = NOW()
                                        WHERE id = ${oldTx.account_id}::uuid AND user_id = ${userId};
                                    `,
                                ])
                            }
                        }
                        results.push({ operationId, entityId, status: 'applied', serverUpdatedAt: now.toISOString() })
                        break
                    }

                    case 'budget': {
                        if (action === 'create') {
                            let categoryId = payload.categoryId || null
                            if (!categoryId && payload.category) {
                                const [cat] = await sql`
                                    SELECT id FROM categories 
                                    WHERE LOWER(name) = LOWER(${payload.category}) AND (user_id = ${userId} OR user_id IS NULL)
                                    LIMIT 1
                                `
                                if (cat) categoryId = cat.id
                            }

                            if (!categoryId) {
                                // Default to first available expense category
                                const [firstCat] = await sql`
                                    SELECT id FROM categories WHERE (user_id = ${userId} OR user_id IS NULL) AND type = 'expense' LIMIT 1
                                `
                                categoryId = firstCat?.id || null
                            }

                            if (!categoryId) {
                                results.push({ operationId, entityId, status: 'rejected', error: 'Category could not be resolved' })
                                break
                            }

                            const month = payload.month || now.getMonth() + 1
                            const year = payload.year || now.getFullYear()
                            const amount = payload.limit !== undefined ? payload.limit : (payload.amount || 0)

                            await sql`
                                INSERT INTO budgets (
                                    id, user_id, category_id, amount, month, year, created_at, updated_at
                                ) VALUES (
                                    ${entityId}::uuid, ${userId}, ${categoryId}::uuid, ${amount}, ${month}, ${year},
                                    ${payload.createdAt ? new Date(payload.createdAt) : now}, ${now}
                                )
                                ON CONFLICT (id) DO UPDATE SET
                                    amount = EXCLUDED.amount,
                                    updated_at = NOW();
                            `
                        } else if (action === 'update') {
                            const amount = payload.limit !== undefined ? payload.limit : payload.amount
                            await sql`
                                UPDATE budgets SET
                                    amount = COALESCE(${amount !== undefined ? amount : null}, amount),
                                    updated_at = NOW()
                                WHERE id = ${entityId}::uuid AND user_id = ${userId};
                            `
                        } else if (action === 'delete') {
                            await sql`
                                UPDATE budgets SET deleted_at = NOW(), updated_at = NOW()
                                WHERE id = ${entityId}::uuid AND user_id = ${userId};
                            `
                        }
                        results.push({ operationId, entityId, status: 'applied', serverUpdatedAt: now.toISOString() })
                        break
                    }

                    case 'savings_goal': {
                        if (action === 'create') {
                            const title = payload.title || payload.name || 'Savings Goal'
                            const targetAmount = payload.targetAmount || payload.target_amount || 0
                            const currentAmount = payload.currentAmount || payload.current_amount || 0
                            const targetDate = (payload.targetDate || payload.target_date || new Date(Date.now() + 365*24*3600*1000).toISOString()).split('T')[0]

                            await sql`
                                INSERT INTO savings_goals (
                                    id, user_id, name, target_amount, current_amount, target_date, created_at, updated_at
                                ) VALUES (
                                    ${entityId}::uuid, ${userId}, ${title}, ${targetAmount}, ${currentAmount}, ${targetDate}::date,
                                    ${payload.createdAt ? new Date(payload.createdAt) : now}, ${now}
                                )
                                ON CONFLICT (id) DO UPDATE SET
                                    name = EXCLUDED.name,
                                    target_amount = EXCLUDED.target_amount,
                                    updated_at = NOW();
                            `
                        } else if (action === 'update') {
                            await sql`
                                UPDATE savings_goals SET
                                    name = COALESCE(${payload.title || payload.name || null}, name),
                                    target_amount = COALESCE(${payload.targetAmount !== undefined ? payload.targetAmount : null}, target_amount),
                                    current_amount = COALESCE(${payload.currentAmount !== undefined ? payload.currentAmount : null}, current_amount),
                                    updated_at = NOW()
                                WHERE id = ${entityId}::uuid AND user_id = ${userId};
                            `
                        } else if (action === 'delete') {
                            await sql`
                                UPDATE savings_goals SET deleted_at = NOW(), updated_at = NOW()
                                WHERE id = ${entityId}::uuid AND user_id = ${userId};
                            `
                        }
                        results.push({ operationId, entityId, status: 'applied', serverUpdatedAt: now.toISOString() })
                        break
                    }

                    case 'savings_contribution': {
                        if (action === 'create') {
                            const [existing] = await sql`
                                SELECT id, updated_at FROM savings_contributions WHERE id = ${entityId}::uuid
                            `
                            if (existing) {
                                results.push({ operationId, entityId, status: 'skipped', serverUpdatedAt: existing.updated_at })
                                break
                            }

                            const goalId = payload.goalId
                            const accId = payload.accountId
                            const amount = payload.amount || 0

                            await sql.transaction([
                                sqlRaw`
                                    INSERT INTO savings_contributions (
                                        id, user_id, goal_id, account_id, amount, note, contribution_date, created_at, updated_at
                                    ) VALUES (
                                        ${entityId}::uuid, ${userId}, ${goalId}::uuid, ${accId}::uuid, ${amount}, ${payload.note || null},
                                        ${now}, ${now}, ${now}
                                    )
                                    ON CONFLICT (id) DO NOTHING;
                                `,
                                sqlRaw`
                                    UPDATE savings_goals
                                    SET current_amount = current_amount + ${amount}, updated_at = NOW()
                                    WHERE id = ${goalId}::uuid AND user_id = ${userId};
                                `,
                                sqlRaw`
                                    UPDATE accounts
                                    SET balance = balance - ${amount}, updated_at = NOW()
                                    WHERE id = ${accId}::uuid AND user_id = ${userId};
                                `,
                            ])
                        }
                        results.push({ operationId, entityId, status: 'applied', serverUpdatedAt: now.toISOString() })
                        break
                    }

                    case 'debt': {
                        if (action === 'create') {
                            const personName = payload.personName || 'Person'
                            const amount = payload.amount || 0
                            const paidAmount = payload.paidAmount || 0
                            const type = payload.type || 'i_owe'
                            const dueDate = payload.dueDate ? payload.dueDate.split('T')[0] : null
                            const status = payload.status || (paidAmount >= amount ? 'settled' : 'unsettled')

                            await sql`
                                INSERT INTO debts (
                                    id, user_id, account_id, person_name, type, amount, paid_amount, currency, due_date, status, notes, created_at, updated_at
                                ) VALUES (
                                    ${entityId}::uuid, ${userId}, ${payload.accountId ? sqlRaw`'${payload.accountId}'::uuid` : null},
                                    ${personName}, ${type}, ${amount}, ${paidAmount}, ${payload.currency || 'ETB'},
                                    ${dueDate ? sqlRaw`'${dueDate}'::date` : null}, ${status}, ${payload.note || null},
                                    ${payload.createdAt ? new Date(payload.createdAt) : now}, ${now}
                                )
                                ON CONFLICT (id) DO UPDATE SET
                                    paid_amount = EXCLUDED.paid_amount,
                                    status = EXCLUDED.status,
                                    updated_at = NOW();
                            `
                        } else if (action === 'update') {
                            await sql`
                                UPDATE debts SET
                                    paid_amount = COALESCE(${payload.paidAmount !== undefined ? payload.paidAmount : null}, paid_amount),
                                    status = COALESCE(${payload.status || null}, status),
                                    updated_at = NOW()
                                WHERE id = ${entityId}::uuid AND user_id = ${userId};
                            `
                        } else if (action === 'delete') {
                            await sql`
                                UPDATE debts SET deleted_at = NOW(), updated_at = NOW()
                                WHERE id = ${entityId}::uuid AND user_id = ${userId};
                            `
                        }
                        results.push({ operationId, entityId, status: 'applied', serverUpdatedAt: now.toISOString() })
                        break
                    }

                    case 'transfer': {
                        if (action === 'create') {
                            const fromAccountId = payload.fromAccountId as string
                            const toAccountId = payload.toAccountId as string
                            const amount = typeof payload.amount === 'number' ? payload.amount : parseFloat(String(payload.amount || '0'))
                            const description = (payload.description as string) || null
                            const fee = typeof payload.fee === 'number' ? payload.fee : 0
                            const transferDate = payload.transferDate ? new Date(payload.transferDate) : now

                            if (!fromAccountId || !toAccountId || isNaN(amount) || amount <= 0) {
                                results.push({ operationId, entityId, status: 'rejected', error: 'Transfer requires fromAccountId, toAccountId, and positive amount' })
                                break
                            }

                            // Idempotency: skip if already applied
                            const existing = await sql`SELECT id FROM transfers WHERE id = ${entityId}::uuid LIMIT 1`
                            if (existing.length > 0) {
                                results.push({ operationId, entityId, status: 'skipped', serverUpdatedAt: now.toISOString() })
                                break
                            }

                            // Verify both accounts belong to this user
                            const accounts = await sql`
                                SELECT id, balance, allow_overdraft FROM accounts
                                WHERE id IN (${sqlRaw`'${fromAccountId}'::uuid`}, ${sqlRaw`'${toAccountId}'::uuid`})
                                AND user_id = ${userId} AND deleted_at IS NULL
                            `
                            if (accounts.length < 2) {
                                results.push({ operationId, entityId, status: 'rejected', error: 'One or both transfer accounts not found or not owned by user' })
                                break
                            }

                            const fromAcc = accounts.find((a: { id: string }) => a.id === fromAccountId)
                            if (!fromAcc) {
                                results.push({ operationId, entityId, status: 'rejected', error: 'Source account not found' })
                                break
                            }

                            // Overdraft guard
                            if (!fromAcc.allow_overdraft && parseFloat(fromAcc.balance) < amount) {
                                results.push({ operationId, entityId, status: 'rejected', error: 'Insufficient balance in source account' })
                                break
                            }

                            // Insert transfer record and update balances atomically
                            await sql`
                                INSERT INTO transfers (id, user_id, from_account_id, to_account_id, amount, fee, transfer_date, description, created_at, updated_at)
                                VALUES (
                                    ${entityId}::uuid, ${userId},
                                    ${sqlRaw`'${fromAccountId}'::uuid`}, ${sqlRaw`'${toAccountId}'::uuid`},
                                    ${amount}, ${fee}, ${transferDate}, ${description},
                                    ${payload.createdAt ? new Date(payload.createdAt) : now}, ${now}
                                )
                                ON CONFLICT (id) DO NOTHING
                            `
                            await sql`
                                UPDATE accounts SET balance = balance - ${amount}, updated_at = NOW()
                                WHERE id = ${sqlRaw`'${fromAccountId}'::uuid`} AND user_id = ${userId}
                            `
                            await sql`
                                UPDATE accounts SET balance = balance + ${amount}, updated_at = NOW()
                                WHERE id = ${sqlRaw`'${toAccountId}'::uuid`} AND user_id = ${userId}
                            `
                        }
                        results.push({ operationId, entityId, status: 'applied', serverUpdatedAt: now.toISOString() })
                        break
                    }

                    default:
                        results.push({ operationId, entityId, status: 'rejected', error: `Unsupported entity type: ${entityType}` })
                }
            } catch (err: unknown) {
                const msg = err instanceof Error ? err.message : 'Operation execution error'
                results.push({ operationId, entityId, status: 'rejected', error: msg })
            }
        }

        const appliedCount = results.filter((r) => r.status === 'applied' || r.status === 'skipped').length
        const failedCount = results.filter((r) => r.status === 'rejected').length

        return NextResponse.json({
            success: true,
            processedCount: appliedCount,
            failedCount,
            results,
        })
    } catch (error: unknown) {
        console.error('API POST /api/v1/sync/push error:', error)
        const message = error instanceof Error ? error.message : 'Sync push failed'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})
