import { sql, sqlRaw } from '@/lib/db'
import { TransactionType } from '@/types'

export interface CreateTransactionServiceInput {
    accountId: string
    categoryId?: string | null
    amount: number
    type: 'income' | 'expense' | 'transfer'
    description?: string | null
    transactionDate: string // YYYY-MM-DD
    source?: 'manual' | 'bank_sms'
}

export interface GetTransactionsFilter {
    limit?: number
    offset?: number
    type?: string
    accountId?: string
    categoryId?: string
    startDate?: string
    endDate?: string
}

/**
 * Security Guard: Verifies that an Account belongs strictly to the current user
 */
export async function verifyAccountOwnership(accountId: string, userId: string): Promise<boolean> {
    if (!accountId) return false
    const [row] = await sql`
        SELECT id FROM accounts
        WHERE id = ${accountId} AND user_id = ${userId}
        LIMIT 1
    `
    return Boolean(row)
}

/**
 * Security Guard: Verifies category access for current user
 */
export async function verifyCategoryAccess(categoryId: string, userId: string): Promise<boolean> {
    if (!categoryId) return true
    const [row] = await sql`
        SELECT id FROM categories
        WHERE id = ${categoryId} AND (user_id = ${userId} OR user_id IS NULL)
        LIMIT 1
    `
    return Boolean(row)
}

/**
 * Fetch paginated & filtered transactions for user
 */
export async function getTransactions(userId: string, filter: GetTransactionsFilter = {}) {
    const limit = Math.min(filter.limit || 50, 200)
    const offset = filter.offset || 0

    const rows = await sql`
        SELECT
          t.id,
          t.user_id,
          t.account_id,
          t.category_id,
          t.type,
          t.amount,
          t.currency,
          t.base_amount_etb,
          t.description,
          t.source,
          t.transaction_date,
          t.created_at,
          a.name AS account_name,
          c.name AS category_name,
          c.icon AS category_icon
        FROM transactions t
        LEFT JOIN accounts a ON t.account_id = a.id
        LEFT JOIN categories c ON t.category_id = c.id
        WHERE t.user_id = ${userId}
          AND (${filter.type || null}::text IS NULL OR t.type = ${filter.type || null})
          AND (${filter.accountId || null}::uuid IS NULL OR t.account_id = ${filter.accountId || null}::uuid)
          AND (${filter.categoryId || null}::uuid IS NULL OR t.category_id = ${filter.categoryId || null}::uuid)
          AND (${filter.startDate || null}::text IS NULL OR t.transaction_date >= ${filter.startDate || null}::date)
          AND (${filter.endDate || null}::text IS NULL OR t.transaction_date <= ${filter.endDate || null}::date)
        ORDER BY t.transaction_date DESC, t.created_at DESC
        LIMIT ${limit} OFFSET ${offset}
    `

    return rows.map((r) => ({
        id: r.id,
        user_id: r.user_id,
        account_id: r.account_id,
        category_id: r.category_id,
        type: r.type as TransactionType,
        amount: parseFloat(r.amount),
        currency: r.currency || 'ETB',
        base_amount_etb: parseFloat(r.base_amount_etb || r.amount),
        description: r.description,
        source: (r.source || 'manual') as 'manual' | 'bank_sms',
        transaction_date: r.transaction_date,
        created_at: r.created_at,
        account_name: r.account_name,
        category_name: r.category_name,
        category_icon: r.category_icon,
    }))
}

/**
 * Create transaction and mutate account balance atomically
 */
export async function createTransaction(userId: string, input: CreateTransactionServiceInput) {
    const { accountId, categoryId, amount, type, description, transactionDate, source = 'manual' } = input

    if (!accountId) {
        throw new Error('Account ID is required.')
    }
    if (!amount || amount <= 0) {
        throw new Error('Amount must be greater than zero.')
    }
    if (!['income', 'expense', 'transfer'].includes(type.toLowerCase())) {
        throw new Error('Invalid transaction type.')
    }
    if (!transactionDate) {
        throw new Error('Transaction date is required (YYYY-MM-DD).')
    }

    // 1. Account Ownership Check
    const isOwner = await verifyAccountOwnership(accountId, userId)
    if (!isOwner) {
        throw new Error('FORBIDDEN: Target account does not belong to user.')
    }

    // 2. Category Check
    if (categoryId) {
        const isCategoryValid = await verifyCategoryAccess(categoryId, userId)
        if (!isCategoryValid) {
            throw new Error('FORBIDDEN: Invalid category selection.')
        }
    }

    const normalizedType = type.toLowerCase()

    // 3. Balance Check for expenses
    if (normalizedType === 'expense') {
        const [acc] = await sql`
            SELECT balance, allow_overdraft FROM accounts WHERE id = ${accountId} AND user_id = ${userId}
        `
        if (acc && !acc.allow_overdraft && parseFloat(acc.balance) < amount) {
            throw new Error(
                `Insufficient funds. Account balance cannot be negative (Available: ${parseFloat(acc.balance).toFixed(2)}).`
            )
        }
    }

    const balanceDelta = normalizedType === 'income' ? amount : -amount
    const txId = crypto.randomUUID()

    // 4. Atomic Execution
    await sql.transaction([
        sqlRaw`
          INSERT INTO transactions (
            id,
            user_id,
            account_id,
            category_id,
            amount,
            base_amount_etb,
            type,
            description,
            source,
            transaction_date,
            created_at
          ) VALUES (
            ${txId},
            ${userId},
            ${accountId},
            ${categoryId || null},
            ${amount},
            ${amount},
            ${normalizedType},
            ${description?.trim() || null},
            ${source},
            ${transactionDate}::date,
            NOW()
          )
        `,
        sqlRaw`
          UPDATE accounts
          SET balance = balance + ${balanceDelta}, updated_at = NOW()
          WHERE id = ${accountId} AND user_id = ${userId}
        `
    ])

    return {
        id: txId,
        user_id: userId,
        account_id: accountId,
        category_id: categoryId,
        amount,
        type: normalizedType,
        description: description?.trim() || null,
        transaction_date: transactionDate,
        currency: 'ETB',
    }
}

/**
 * Fetch a single transaction by ID
 */
export async function getTransactionById(userId: string, transactionId: string) {
    const [row] = await sql`
        SELECT
          t.id,
          t.user_id,
          t.account_id,
          t.category_id,
          t.type,
          t.amount,
          t.currency,
          t.base_amount_etb,
          t.description,
          t.source,
          t.transaction_date,
          t.created_at,
          a.name AS account_name,
          c.name AS category_name,
          c.icon AS category_icon
        FROM transactions t
        LEFT JOIN accounts a ON t.account_id = a.id
        LEFT JOIN categories c ON t.category_id = c.id
        WHERE t.id = ${transactionId} AND t.user_id = ${userId}
        LIMIT 1
    `
    if (!row) return null
    return {
        id: row.id,
        user_id: row.user_id,
        account_id: row.account_id,
        category_id: row.category_id,
        type: row.type as TransactionType,
        amount: parseFloat(row.amount),
        currency: row.currency || 'ETB',
        base_amount_etb: parseFloat(row.base_amount_etb || row.amount),
        description: row.description,
        transaction_date: row.transaction_date,
        created_at: row.created_at,
        account_name: row.account_name,
        category_name: row.category_name,
        category_icon: row.category_icon,
    }
}

export interface UpdateTransactionServiceInput {
    accountId?: string
    categoryId?: string | null
    amount: number
    type: 'income' | 'expense' | 'transfer'
    description?: string | null
    transactionDate: string
}

/**
 * Update transaction with balance integrity preservation
 */
export async function updateTransaction(
    userId: string,
    transactionId: string,
    input: UpdateTransactionServiceInput
) {
    const { amount, type, accountId, categoryId, transactionDate, description } = input

    const [original] = await sql`
      SELECT account_id, amount, type
      FROM transactions
      WHERE id = ${transactionId} AND user_id = ${userId}
    `
    if (!original) {
        throw new Error('Transaction not found or access denied.')
    }

    const targetAccountId = accountId || original.account_id

    const isOwner = await verifyAccountOwnership(targetAccountId, userId)
    if (!isOwner) {
        throw new Error('FORBIDDEN: Target account does not belong to user.')
    }

    if (categoryId) {
        const isCategoryValid = await verifyCategoryAccess(categoryId, userId)
        if (!isCategoryValid) {
            throw new Error('FORBIDDEN: Invalid category selection.')
        }
    }

    const originalDelta = original.type === 'income'
        ? -parseFloat(original.amount)
        : parseFloat(original.amount)
    const newDelta = type === 'income' ? amount : -amount

    const isSameAccount = original.account_id === targetAccountId

    if (isSameAccount) {
        const combinedDelta = originalDelta + newDelta
        await sql.transaction([
            sqlRaw`
              UPDATE transactions
              SET
                category_id = ${categoryId || null},
                amount = ${amount},
                base_amount_etb = ${amount},
                type = ${type},
                description = ${description?.trim() || null},
                transaction_date = ${transactionDate}::date
              WHERE id = ${transactionId} AND user_id = ${userId}
            `,
            sqlRaw`
              UPDATE accounts
              SET balance = balance + ${combinedDelta}, updated_at = NOW()
              WHERE id = ${targetAccountId} AND user_id = ${userId}
            `
        ])
    } else {
        await sql.transaction([
            sqlRaw`
              UPDATE accounts
              SET balance = balance + ${originalDelta}, updated_at = NOW()
              WHERE id = ${original.account_id} AND user_id = ${userId}
            `,
            sqlRaw`
              UPDATE accounts
              SET balance = balance + ${newDelta}, updated_at = NOW()
              WHERE id = ${targetAccountId} AND user_id = ${userId}
            `,
            sqlRaw`
              UPDATE transactions
              SET
                account_id = ${targetAccountId},
                category_id = ${categoryId || null},
                amount = ${amount},
                base_amount_etb = ${amount},
                type = ${type},
                description = ${description?.trim() || null},
                transaction_date = ${transactionDate}::date
              WHERE id = ${transactionId} AND user_id = ${userId}
            `
        ])
    }

    return { success: true }
}

/**
 * Delete transaction and atomically revert account balance
 */
export async function deleteTransaction(userId: string, transactionId: string) {
    const [tx] = await sql`
      SELECT account_id, amount, type
      FROM transactions
      WHERE id = ${transactionId} AND user_id = ${userId}
    `
    if (!tx) {
        throw new Error('Transaction not found or access denied.')
    }

    const revertDelta = tx.type === 'income' ? -parseFloat(tx.amount) : parseFloat(tx.amount)

    await sql.transaction([
        sqlRaw`
          UPDATE accounts
          SET balance = balance + ${revertDelta}, updated_at = NOW()
          WHERE id = ${tx.account_id} AND user_id = ${userId}
        `,
        sqlRaw`
          DELETE FROM transactions
          WHERE id = ${transactionId} AND user_id = ${userId}
        `
    ])

    return { success: true }
}

