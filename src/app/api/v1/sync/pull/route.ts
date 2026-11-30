import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { sql } from '@/lib/db'
import { ensureTablesExist } from '@/lib/db/init-db'

export const GET = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        await ensureTablesExist()

        const { searchParams } = new URL(req.url)
        const sinceParam = searchParams.get('since')
        const limitParam = searchParams.get('limit')
        const limit = limitParam ? Math.min(parseInt(limitParam, 10), 500) : 250

        let sinceDate: Date | null = null
        if (sinceParam && sinceParam !== '0') {
            const parsed = new Date(sinceParam)
            if (!isNaN(parsed.getTime())) {
                sinceDate = parsed
            }
        }

        const now = new Date()

        // 1. Accounts
        const accounts = await sql`
            SELECT id, user_id, name, type, currency, balance, allow_overdraft, is_archived, created_at, updated_at
            FROM accounts
            WHERE user_id = ${userId}
              AND deleted_at IS NULL
              AND (${sinceDate ? sql`updated_at > ${sinceDate}` : sql`TRUE`})
            ORDER BY updated_at ASC
            LIMIT ${limit};
        `

        const accountTombstones = sinceDate
            ? (await sql`
                SELECT id FROM accounts
                WHERE user_id = ${userId}
                  AND deleted_at IS NOT NULL
                  AND deleted_at > ${sinceDate}
                LIMIT ${limit};
            `).map((r) => r.id)
            : []

        // 2. Transactions
        const transactions = await sql`
            SELECT
              t.id,
              t.user_id,
              t.account_id,
              t.category_id,
              t.type,
              t.amount,
              t.currency,
              t.description,
              t.transaction_date,
              t.created_at,
              t.updated_at,
              a.name AS account_name,
              c.name AS category_name
            FROM transactions t
            LEFT JOIN accounts a ON t.account_id = a.id
            LEFT JOIN categories c ON t.category_id = c.id
            WHERE t.user_id = ${userId}
              AND t.deleted_at IS NULL
              AND (${sinceDate ? sql`t.updated_at > ${sinceDate}` : sql`TRUE`})
            ORDER BY t.updated_at ASC
            LIMIT ${limit};
        `

        const transactionTombstones = sinceDate
            ? (await sql`
                SELECT id FROM transactions
                WHERE user_id = ${userId}
                  AND deleted_at IS NOT NULL
                  AND deleted_at > ${sinceDate}
                LIMIT ${limit};
            `).map((r) => r.id)
            : []

        // 3. Budgets
        const budgets = await sql`
            SELECT
              b.id,
              b.user_id,
              b.category_id,
              b.amount,
              b.month,
              b.year,
              b.created_at,
              b.updated_at,
              c.name AS category_name
            FROM budgets b
            LEFT JOIN categories c ON b.category_id = c.id
            WHERE b.user_id = ${userId}
              AND b.deleted_at IS NULL
              AND (${sinceDate ? sql`b.updated_at > ${sinceDate}` : sql`TRUE`})
            ORDER BY b.updated_at ASC
            LIMIT ${limit};
        `

        const budgetTombstones = sinceDate
            ? (await sql`
                SELECT id FROM budgets
                WHERE user_id = ${userId}
                  AND deleted_at IS NOT NULL
                  AND deleted_at > ${sinceDate}
                LIMIT ${limit};
            `).map((r) => r.id)
            : []

        // 4. Savings Goals
        const savingsGoals = await sql`
            SELECT id, user_id, name, target_amount, current_amount, target_date, created_at, updated_at
            FROM savings_goals
            WHERE user_id = ${userId}
              AND deleted_at IS NULL
              AND (${sinceDate ? sql`updated_at > ${sinceDate}` : sql`TRUE`})
            ORDER BY updated_at ASC
            LIMIT ${limit};
        `

        const goalTombstones = sinceDate
            ? (await sql`
                SELECT id FROM savings_goals
                WHERE user_id = ${userId}
                  AND deleted_at IS NOT NULL
                  AND deleted_at > ${sinceDate}
                LIMIT ${limit};
            `).map((r) => r.id)
            : []

        // 5. Savings Contributions
        const savingsContributions = await sql`
            SELECT id, user_id, goal_id, account_id, amount, note, contribution_date, created_at, updated_at
            FROM savings_contributions
            WHERE user_id = ${userId}
              AND deleted_at IS NULL
              AND (${sinceDate ? sql`updated_at > ${sinceDate}` : sql`TRUE`})
            ORDER BY updated_at ASC
            LIMIT ${limit};
        `

        // 6. Debts
        const debts = await sql`
            SELECT id, user_id, account_id, person_name, type, amount, paid_amount, currency, due_date, status, notes, created_at, updated_at
            FROM debts
            WHERE user_id = ${userId}
              AND deleted_at IS NULL
              AND (${sinceDate ? sql`updated_at > ${sinceDate}` : sql`TRUE`})
            ORDER BY updated_at ASC
            LIMIT ${limit};
        `

        const debtTombstones = sinceDate
            ? (await sql`
                SELECT id FROM debts
                WHERE user_id = ${userId}
                  AND deleted_at IS NOT NULL
                  AND deleted_at > ${sinceDate}
                LIMIT ${limit};
            `).map((r) => r.id)
            : []

        // 7. Categories
        const categories = await sql`
            SELECT id, user_id, name, type, icon, color, is_system, created_at
            FROM categories
            WHERE (user_id = ${userId} OR user_id IS NULL)
              AND deleted_at IS NULL
            ORDER BY name ASC;
        `

        return NextResponse.json({
            success: true,
            syncTimestamp: now.toISOString(),
            hasMore:
                accounts.length >= limit ||
                transactions.length >= limit ||
                budgets.length >= limit ||
                savingsGoals.length >= limit ||
                debts.length >= limit,
            data: {
                accounts: accounts.map((a) => ({
                    id: a.id,
                    name: a.name,
                    type: a.type,
                    currency: a.currency,
                    balance: parseFloat(a.balance),
                    isArchived: a.is_archived,
                    allowOverdraft: a.allow_overdraft,
                    createdAt: a.created_at,
                    updatedAt: a.updated_at,
                })),
                transactions: transactions.map((t) => ({
                    id: t.id,
                    accountId: t.account_id,
                    accountName: t.account_name,
                    categoryId: t.category_id,
                    categoryName: t.category_name,
                    type: t.type,
                    amount: parseFloat(t.amount),
                    currency: t.currency,
                    note: t.description,
                    transactionDate: t.transaction_date,
                    createdAt: t.created_at,
                    updatedAt: t.updated_at,
                })),
                budgets: budgets.map((b) => ({
                    id: b.id,
                    categoryId: b.category_id,
                    category: b.category_name || 'General',
                    limit: parseFloat(b.amount),
                    month: b.month,
                    year: b.year,
                    createdAt: b.created_at,
                    updatedAt: b.updated_at,
                })),
                savingsGoals: savingsGoals.map((g) => ({
                    id: g.id,
                    title: g.name,
                    name: g.name,
                    targetAmount: parseFloat(g.target_amount),
                    currentAmount: parseFloat(g.current_amount),
                    targetDate: g.target_date,
                    createdAt: g.created_at,
                    updatedAt: g.updated_at,
                })),
                savingsContributions: savingsContributions.map((c) => ({
                    id: c.id,
                    goalId: c.goal_id,
                    accountId: c.account_id,
                    amount: parseFloat(c.amount),
                    note: c.note,
                    contributionDate: c.contribution_date,
                    createdAt: c.created_at,
                    updatedAt: c.updated_at,
                })),
                debts: debts.map((d) => ({
                    id: d.id,
                    accountId: d.account_id,
                    personName: d.person_name,
                    type: d.type,
                    amount: parseFloat(d.amount),
                    paidAmount: parseFloat(d.paid_amount),
                    currency: d.currency,
                    dueDate: d.due_date,
                    status: d.status,
                    note: d.notes,
                    createdAt: d.created_at,
                    updatedAt: d.updated_at,
                })),
                categories: categories.map((c) => ({
                    id: c.id,
                    name: c.name,
                    type: c.type,
                    icon: c.icon,
                    color: c.color,
                    isSystem: c.is_system,
                })),
            },
            tombstones: {
                accounts: accountTombstones,
                transactions: transactionTombstones,
                budgets: budgetTombstones,
                savingsGoals: goalTombstones,
                debts: debtTombstones,
            },
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/sync/pull error:', error)
        const message = error instanceof Error ? error.message : 'Sync pull failed'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})
