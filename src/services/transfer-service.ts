import { sql, sqlRaw } from '@/lib/db'
import { ensureTablesExist } from '@/lib/db/init-db'
import { verifyAccountOwnership } from '@/lib/security-guards'

export interface ExecuteTransferInput {
    fromAccountId: string
    toAccountId: string
    amount: number
    fee?: number
    transferDate?: string
    description?: string
}

export async function executeTransfer(userId: string, input: ExecuteTransferInput) {
    await ensureTablesExist()

    const { fromAccountId, toAccountId, amount, fee = 0, transferDate, description } = input

    if (!fromAccountId || !toAccountId) {
        throw new Error('Source and destination account IDs are required.')
    }

    if (amount <= 0) {
        throw new Error('Transfer amount must be greater than zero.')
    }

    if (fromAccountId === toAccountId) {
        throw new Error('From and To accounts must be different.')
    }

    const isFromOwner = await verifyAccountOwnership(fromAccountId, userId)
    const isToOwner = await verifyAccountOwnership(toAccountId, userId)

    if (!isFromOwner || !isToOwner) {
        throw new Error('Account not found or access denied.')
    }

    const totalDeduction = amount + (fee || 0)
    const dateStr = transferDate
        ? new Date(transferDate).toISOString()
        : new Date().toISOString()

    const fromFirst = fromAccountId < toAccountId

    const deductFromStmt = sqlRaw`
        WITH guard AS (
          SELECT 1 / (CASE WHEN allow_overdraft = false AND balance < ${totalDeduction} THEN 0 ELSE 1 END) as ok
          FROM accounts
          WHERE id = ${fromAccountId} AND user_id = ${userId}
        )
        UPDATE accounts
        SET balance = balance - ${totalDeduction}, updated_at = NOW()
        FROM guard
        WHERE accounts.id = ${fromAccountId} AND accounts.user_id = ${userId}
          AND guard.ok = 1
        RETURNING accounts.id
    `
    const addToStmt = sqlRaw`
        UPDATE accounts
        SET balance = balance + ${amount}, updated_at = NOW()
        WHERE id = ${toAccountId} AND user_id = ${userId}
    `
    const insertStmt = sqlRaw`
        INSERT INTO transfers (
            user_id,
            from_account_id,
            to_account_id,
            amount,
            fee,
            description,
            transfer_date,
            created_at
        ) VALUES (
            ${userId},
            ${fromAccountId},
            ${toAccountId},
            ${amount},
            ${fee},
            ${description?.trim() || null},
            ${dateStr}::timestamptz,
            NOW()
        )
    `

    try {
        fromFirst
            ? await sql.transaction([deductFromStmt, addToStmt, insertStmt], { isolationLevel: 'Serializable' })
            : await sql.transaction([addToStmt, deductFromStmt, insertStmt], { isolationLevel: 'Serializable' })

        return { success: true }
    } catch (error: any) {
        console.error('Transfer execution error:', error)
        if (error?.code === '22012') {
            throw new Error('The source account does not have enough balance to complete this transfer.')
        }
        throw new Error(error?.message || 'Failed to complete transfer.')
    }
}
