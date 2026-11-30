import { sql, sqlRaw } from '@/lib/db'
import { ensureTablesExist } from '@/lib/db/init-db'
import { verifyAccountOwnership } from '@/lib/security-guards'

export interface CreateDebtInput {
    personName: string
    amount: number
    type: 'i_owe' | 'owed_to_me' | 'owed_by_me'
    accountId?: string | null
    dueDate?: string | null
    currency?: string
    notes?: string | null
}

export interface UpdateDebtInput {
    personName?: string
    amount?: number
    type?: 'i_owe' | 'owed_to_me' | 'owed_by_me'
    dueDate?: string | null
    notes?: string | null
}

export interface RepayDebtInput {
    accountId: string
    amount: number
    note?: string | null
}

function normalizeDebtType(type: string): string {
    const lower = type.toLowerCase()
    if (lower === 'i_owe' || lower === 'owed_by_me') return 'owed_by_me'
    return 'owed_to_me'
}

/**
 * Fetch all debts for user
 */
export async function getDebts(userId: string) {
    await ensureTablesExist()

    const rows = await sql`
        SELECT 
          d.id, d.user_id, d.account_id, d.person_name, d.type, d.amount, d.paid_amount, d.currency,
          d.due_date, d.status, d.notes, d.created_at, d.updated_at,
          a.name AS account_name
        FROM debts d
        LEFT JOIN accounts a ON d.account_id = a.id
        WHERE d.user_id = ${userId}
        ORDER BY 
          CASE WHEN d.status = 'settled' THEN 2 ELSE 1 END,
          d.due_date ASC NULLS LAST,
          d.created_at DESC
    `

    return rows.map((r) => {
        const total = parseFloat(r.amount)
        const paid = parseFloat(r.paid_amount)
        const remaining = Math.max(0, total - paid)
        const normalizedType = r.type === 'owed_by_me' ? 'i_owe' : 'owed_to_me'
        const isSettled = r.status === 'settled' || paid >= total

        return {
            id: r.id,
            userId: r.user_id,
            personName: r.person_name,
            amount: total,
            paidAmount: paid,
            remainingAmount: remaining,
            type: normalizedType,
            currency: r.currency || 'ETB',
            dueDate: r.due_date,
            isSettled,
            status: r.status,
            note: r.notes,
            accountId: r.account_id,
            accountName: r.account_name,
            percentage: total > 0 ? (paid / total) : 0,
            createdAt: r.created_at,
            updatedAt: r.updated_at,
        }
    })
}

/**
 * Fetch a single debt by ID
 */
export async function getDebtById(userId: string, debtId: string) {
    await ensureTablesExist()

    const [r] = await sql`
        SELECT 
          d.id, d.user_id, d.account_id, d.person_name, d.type, d.amount, d.paid_amount, d.currency,
          d.due_date, d.status, d.notes, d.created_at, d.updated_at,
          a.name AS account_name
        FROM debts d
        LEFT JOIN accounts a ON d.account_id = a.id
        WHERE d.id = ${debtId} AND d.user_id = ${userId}
        LIMIT 1
    `
    if (!r) return null

    const total = parseFloat(r.amount)
    const paid = parseFloat(r.paid_amount)
    const remaining = Math.max(0, total - paid)
    const normalizedType = r.type === 'owed_by_me' ? 'i_owe' : 'owed_to_me'

    return {
        id: r.id,
        userId: r.user_id,
        personName: r.person_name,
        amount: total,
        paidAmount: paid,
        remainingAmount: remaining,
        type: normalizedType,
        currency: r.currency || 'ETB',
        dueDate: r.due_date,
        isSettled: r.status === 'settled' || paid >= total,
        status: r.status,
        note: r.notes,
        accountId: r.account_id,
        accountName: r.account_name,
        percentage: total > 0 ? (paid / total) : 0,
        createdAt: r.created_at,
        updatedAt: r.updated_at,
    }
}

/**
 * Create a new debt or loan entry
 */
export async function createDebt(userId: string, input: CreateDebtInput) {
    const { personName, amount, currency = 'ETB', dueDate, notes, accountId } = input

    if (!personName || !personName.trim()) {
        throw new Error('Person name is required')
    }
    if (amount <= 0) {
        throw new Error('Amount must be greater than zero')
    }

    await ensureTablesExist()

    const dbType = normalizeDebtType(input.type)
    const dueDateStr = dueDate ? new Date(dueDate).toISOString().split('T')[0] : null

    // If accountId is provided, atomically adjust account balance and log transaction
    if (accountId) {
        const isOwner = await verifyAccountOwnership(accountId, userId)
        if (!isOwner) throw new Error('Account not found or access denied')

        const [account] = await sql`
            SELECT id, name, balance, allow_overdraft FROM accounts WHERE id = ${accountId} AND user_id = ${userId}
        `
        if (!account) throw new Error('Account not found')

        const isBorrowed = dbType === 'owed_by_me'
        const accountBalance = parseFloat(account.balance)

        if (!isBorrowed && !account.allow_overdraft && accountBalance < amount) {
            throw new Error(
                `Insufficient balance to lend ${amount.toFixed(2)} ${currency}. Available: ${accountBalance.toFixed(2)} ${currency}.`
            )
        }

        const txnType = isBorrowed ? 'income' : 'expense'
        const description = isBorrowed
            ? `Borrowed from ${personName.trim()}`
            : `Loaned to ${personName.trim()}`

        const [category] = await sql`
            SELECT id FROM categories
            WHERE (user_id = ${userId} OR user_id IS NULL) AND type = ${txnType}
            ORDER BY created_at ASC LIMIT 1
        `
        const categoryId = category?.id || null

        const balanceDelta = isBorrowed ? amount : -amount

        const accountUpdateQuery = sqlRaw`
            UPDATE accounts
            SET balance = balance + ${balanceDelta}, updated_at = NOW()
            WHERE id = ${accountId} AND user_id = ${userId}
        `

        const [inserted] = await sql.transaction([
            sqlRaw`
                INSERT INTO debts (
                  user_id, account_id, person_name, type, amount, paid_amount, currency, due_date, status, notes
                ) VALUES (
                  ${userId}, ${accountId}, ${personName.trim()}, ${dbType}, ${amount}, 0.00, ${currency}, ${dueDateStr}::date, 'unsettled', ${notes?.trim() || null}
                )
                RETURNING *
            `,
            sqlRaw`
                INSERT INTO transactions (
                  user_id, account_id, category_id, type, amount, base_amount_etb, description, transaction_date, created_at
                ) VALUES (
                  ${userId}, ${accountId}, ${categoryId}, ${txnType}, ${amount}, ${amount}, ${description}, CURRENT_DATE, NOW()
                )
            `,
            accountUpdateQuery,
        ])

        return {
            id: inserted.id,
            personName: inserted.person_name,
            amount: parseFloat(inserted.amount),
            paidAmount: 0,
            remainingAmount: parseFloat(inserted.amount),
            type: input.type === 'owed_by_me' ? 'i_owe' : input.type,
            currency: inserted.currency,
            dueDate: inserted.due_date,
            isSettled: false,
            note: inserted.notes,
        }
    }

    const [inserted] = await sql`
        INSERT INTO debts (
          user_id, person_name, type, amount, paid_amount, currency, due_date, status, notes
        ) VALUES (
          ${userId}, ${personName.trim()}, ${dbType}, ${amount}, 0.00, ${currency}, ${dueDateStr}::date, 'unsettled', ${notes?.trim() || null}
        )
        RETURNING *
    `

    return {
        id: inserted.id,
        personName: inserted.person_name,
        amount: parseFloat(inserted.amount),
        paidAmount: 0,
        remainingAmount: parseFloat(inserted.amount),
        type: input.type === 'owed_by_me' ? 'i_owe' : input.type,
        currency: inserted.currency,
        dueDate: inserted.due_date,
        isSettled: false,
        note: inserted.notes,
    }
}

/**
 * Record a full or partial repayment toward a debt
 */
export async function repayDebt(userId: string, debtId: string, input: RepayDebtInput) {
    const { amount, accountId, note } = input
    if (amount <= 0) throw new Error('Repayment amount must be greater than zero')

    await ensureTablesExist()

    const [debt] = await sql`
        SELECT * FROM debts WHERE id = ${debtId} AND user_id = ${userId}
    `
    if (!debt) throw new Error('Debt record not found')

    const total = parseFloat(debt.amount)
    const currentPaid = parseFloat(debt.paid_amount)
    const remaining = total - currentPaid

    if (amount > remaining + 0.01) {
        throw new Error(`Repayment amount (${amount.toFixed(2)}) exceeds remaining balance (${remaining.toFixed(2)})`)
    }

    const newPaid = Math.min(total, currentPaid + amount)
    const newStatus = newPaid >= total ? 'settled' : 'partial'
    const isOwedByMe = debt.type === 'owed_by_me'

    if (accountId) {
        const isOwner = await verifyAccountOwnership(accountId, userId)
        if (!isOwner) throw new Error('Account not found or access denied')

        const txnType = isOwedByMe ? 'expense' : 'income'
        const description = isOwedByMe
            ? (note || `Debt Repayment to ${debt.person_name}`)
            : (note || `Loan Collection from ${debt.person_name}`)

        const [category] = await sql`
            SELECT id FROM categories
            WHERE (user_id = ${userId} OR user_id IS NULL) AND type = ${txnType}
            ORDER BY created_at ASC LIMIT 1
        `
        const categoryId = category?.id || null

        const balanceDelta = isOwedByMe ? -amount : amount

        await sql.transaction([
            sqlRaw`
              UPDATE debts
              SET
                paid_amount = ${newPaid},
                status = ${newStatus},
                updated_at = NOW()
              WHERE id = ${debtId} AND user_id = ${userId}
            `,
            sqlRaw`
              INSERT INTO transactions (
                user_id, account_id, category_id, type, amount, base_amount_etb, description, transaction_date, created_at
              ) VALUES (
                ${userId}, ${accountId}, ${categoryId}, ${txnType}, ${amount}, ${amount}, ${description}, CURRENT_DATE, NOW()
              )
            `,
            sqlRaw`
              UPDATE accounts
              SET balance = balance + ${balanceDelta}, updated_at = NOW()
              WHERE id = ${accountId} AND user_id = ${userId}
            `
        ])
    } else {
        await sql`
            UPDATE debts
            SET 
              paid_amount = ${newPaid},
              status = ${newStatus},
              updated_at = NOW()
            WHERE id = ${debtId} AND user_id = ${userId}
        `
    }

    return await getDebtById(userId, debtId)
}

/**
 * Delete a debt record
 */
export async function deleteDebt(userId: string, debtId: string) {
    await ensureTablesExist()

    const [existing] = await sql`
        SELECT id FROM debts WHERE id = ${debtId} AND user_id = ${userId}
    `
    if (!existing) throw new Error('Debt record not found')

    await sql`
        DELETE FROM debts WHERE id = ${debtId} AND user_id = ${userId}
    `

    return { success: true }
}
