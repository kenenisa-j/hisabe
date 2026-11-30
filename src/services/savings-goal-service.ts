import { sql, sqlRaw } from '@/lib/db'
import { ensureTablesExist } from '@/lib/db/init-db'

export interface CreateGoalInput {
    title?: string
    name?: string
    targetAmount?: number
    target_amount?: number
    targetDate?: string | Date
    target_date?: string | Date
    note?: string
    currency?: string
}

export interface UpdateGoalInput {
    title?: string
    name?: string
    targetAmount?: number
    target_amount?: number
    targetDate?: string | Date
    target_date?: string | Date
    note?: string
}

export interface ContributeGoalInput {
    accountId: string
    amount: number
    note?: string
}

/**
 * Fetch all savings goals with calculated progress metrics
 */
export async function getSavingsGoals(userId: string) {
    await ensureTablesExist()

    const rows = await sql`
        SELECT
          id,
          user_id,
          name,
          target_amount,
          current_amount,
          target_date,
          created_at,
          updated_at
        FROM savings_goals
        WHERE user_id = ${userId}
        ORDER BY created_at DESC
    `

    const today = new Date()

    return rows.map((r) => {
        const targetAmount = parseFloat(r.target_amount)
        const currentAmount = parseFloat(r.current_amount)
        const remainingAmount = Math.max(0, targetAmount - currentAmount)
        const percentageCompleted =
            targetAmount > 0
                ? Math.min(Math.round((currentAmount / targetAmount) * 100), 100)
                : 0

        let daysRemaining = 0
        if (r.target_date) {
            const targetDateObj = new Date(r.target_date)
            const diffTime = targetDateObj.getTime() - today.getTime()
            daysRemaining = Math.max(0, Math.ceil(diffTime / (1000 * 60 * 60 * 24)))
        }

        return {
            id: r.id,
            userId: r.user_id,
            title: r.name,
            name: r.name,
            targetAmount,
            target_amount: targetAmount,
            currentAmount,
            current_amount: currentAmount,
            targetDate: r.target_date,
            target_date: r.target_date,
            currency: 'ETB',
            remainingAmount,
            percentageCompleted,
            percentage: targetAmount > 0 ? (currentAmount / targetAmount) : 0,
            isCompleted: currentAmount >= targetAmount,
            daysRemaining,
            createdAt: r.created_at,
            updatedAt: r.updated_at,
        }
    })
}

/**
 * Fetch single goal by ID
 */
export async function getSavingsGoalById(userId: string, goalId: string) {
    await ensureTablesExist()

    const [r] = await sql`
        SELECT
          id,
          user_id,
          name,
          target_amount,
          current_amount,
          target_date,
          created_at,
          updated_at
        FROM savings_goals
        WHERE id = ${goalId} AND user_id = ${userId}
        LIMIT 1
    `
    if (!r) return null

    const targetAmount = parseFloat(r.target_amount)
    const currentAmount = parseFloat(r.current_amount)

    return {
        id: r.id,
        userId: r.user_id,
        title: r.name,
        name: r.name,
        targetAmount,
        target_amount: targetAmount,
        currentAmount,
        current_amount: currentAmount,
        targetDate: r.target_date,
        target_date: r.target_date,
        currency: 'ETB',
        remainingAmount: Math.max(0, targetAmount - currentAmount),
        isCompleted: currentAmount >= targetAmount,
        createdAt: r.created_at,
        updatedAt: r.updated_at,
    }
}

/**
 * Create a new savings goal
 */
export async function createSavingsGoal(userId: string, input: CreateGoalInput) {
    const name = input.title || input.name || ''
    const targetAmount = input.targetAmount || input.target_amount || 0
    const rawTargetDate = input.targetDate || input.target_date

    if (!name.trim()) throw new Error('Goal title/name is required')
    if (targetAmount <= 0) throw new Error('Target amount must be greater than zero')

    const targetDateStr = rawTargetDate
        ? new Date(rawTargetDate).toISOString().split('T')[0]
        : new Date(Date.now() + 90 * 24 * 60 * 60 * 1000).toISOString().split('T')[0]

    await ensureTablesExist()

    const [inserted] = await sql`
        INSERT INTO savings_goals (user_id, name, target_amount, current_amount, target_date)
        VALUES (${userId}, ${name.trim()}, ${targetAmount}, 0.00, ${targetDateStr}::date)
        RETURNING id, user_id, name, target_amount, current_amount, target_date, created_at, updated_at
    `

    return {
        id: inserted.id,
        userId: inserted.user_id,
        title: inserted.name,
        name: inserted.name,
        targetAmount: parseFloat(inserted.target_amount),
        currentAmount: parseFloat(inserted.current_amount),
        targetDate: inserted.target_date,
        currency: 'ETB',
        note: input.note,
    }
}

/**
 * Update an existing savings goal
 */
export async function updateSavingsGoal(userId: string, goalId: string, input: UpdateGoalInput) {
    await ensureTablesExist()

    const [existing] = await sql`
        SELECT * FROM savings_goals WHERE id = ${goalId} AND user_id = ${userId}
    `
    if (!existing) throw new Error('Savings goal not found or access denied')

    const name = input.title || input.name || existing.name
    const targetAmount =
        input.targetAmount !== undefined
            ? input.targetAmount
            : input.target_amount !== undefined
            ? input.target_amount
            : parseFloat(existing.target_amount)

    const rawTargetDate = input.targetDate || input.target_date
    const targetDateStr = rawTargetDate
        ? new Date(rawTargetDate).toISOString().split('T')[0]
        : new Date(existing.target_date).toISOString().split('T')[0]

    const [updated] = await sql`
        UPDATE savings_goals
        SET
          name = ${name.trim()},
          target_amount = ${targetAmount},
          target_date = ${targetDateStr}::date,
          updated_at = NOW()
        WHERE id = ${goalId} AND user_id = ${userId}
        RETURNING id, user_id, name, target_amount, current_amount, target_date, created_at, updated_at
    `

    return {
        id: updated.id,
        userId: updated.user_id,
        title: updated.name,
        name: updated.name,
        targetAmount: parseFloat(updated.target_amount),
        currentAmount: parseFloat(updated.current_amount),
        targetDate: updated.target_date,
        currency: 'ETB',
        note: input.note,
    }
}

/**
 * Delete a savings goal
 */
export async function deleteSavingsGoal(userId: string, goalId: string) {
    await ensureTablesExist()

    const [existing] = await sql`
        SELECT id FROM savings_goals WHERE id = ${goalId} AND user_id = ${userId}
    `
    if (!existing) throw new Error('Savings goal not found or access denied')

    await sql`
        DELETE FROM savings_goals WHERE id = ${goalId} AND user_id = ${userId}
    `

    return { success: true }
}

/**
 * Deposit/contribute money from an account into a savings goal
 * Atomically deducts from account and records an expense transaction
 */
export async function contributeToGoal(userId: string, goalId: string, input: ContributeGoalInput) {
    const { accountId, amount, note } = input
    if (amount <= 0) throw new Error('Deposit amount must be greater than zero')
    if (!accountId) throw new Error('Account ID is required for contribution')

    await ensureTablesExist()

    // 1. Check account balance and overdraft
    const [account] = await sql`
        SELECT id, balance, name, allow_overdraft FROM accounts WHERE id = ${accountId} AND user_id = ${userId}
    `
    if (!account) throw new Error('Account not found')
    if (!account.allow_overdraft && parseFloat(account.balance) < amount) {
        throw new Error(
            `Insufficient account funds. Available: ${parseFloat(account.balance).toFixed(2)} ETB`
        )
    }

    // 2. Fetch goal
    const [goal] = await sql`
        SELECT id, name, current_amount FROM savings_goals WHERE id = ${goalId} AND user_id = ${userId}
    `
    if (!goal) throw new Error('Savings goal not found')

    // 3. Find default expense category
    const [category] = await sql`
        SELECT id FROM categories
        WHERE (user_id = ${userId} OR user_id IS NULL) AND type = 'expense'
        ORDER BY created_at ASC LIMIT 1
    `
    const categoryId = category?.id || null

    const accountUpdateQuery = sqlRaw`
        WITH guard AS (
            SELECT 1 / (CASE WHEN allow_overdraft = false AND balance < ${amount} THEN 0 ELSE 1 END) as ok
            FROM accounts
            WHERE id = ${accountId} AND user_id = ${userId}
        )
        UPDATE accounts
        SET balance = balance - ${amount}, updated_at = NOW()
        FROM guard
        WHERE accounts.id = ${accountId} AND accounts.user_id = ${userId}
          AND guard.ok = 1
    `

    // 4. Atomic Execution
    await sql.transaction([
        sqlRaw`
          UPDATE savings_goals 
          SET current_amount = current_amount + ${amount}, updated_at = NOW() 
          WHERE id = ${goalId} AND user_id = ${userId}
        `,
        accountUpdateQuery,
        sqlRaw`
          INSERT INTO transactions (
            user_id, account_id, category_id, type, amount, base_amount_etb, description, transaction_date, created_at
          ) VALUES (
            ${userId}, ${accountId}, ${categoryId}, 'expense', ${amount}, ${amount},
            ${note ? `Savings: ${goal.name} (${note.trim()})` : `Savings Allocation: ${goal.name}`}, CURRENT_DATE, NOW()
          )
        `,
    ])

    const updatedGoal = await getSavingsGoalById(userId, goalId)
    return updatedGoal
}
