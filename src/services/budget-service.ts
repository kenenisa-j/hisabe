import { sql } from '@/lib/db'
import { verifyCategoryAccess } from '@/lib/security-guards'

export interface CreateBudgetInput {
    categoryId?: string
    category?: string
    amount?: number
    limit?: number
    month?: number
    year?: number
    period?: string
}

export interface UpdateBudgetInput {
    categoryId?: string
    category?: string
    amount?: number
    limit?: number
    month?: number
    year?: number
    period?: string
}

/**
 * Fetch budgets for a given month/year joined with current month's transaction totals
 */
export async function getBudgetsWithProgress(
    userId: string,
    month?: number,
    year?: number
) {
    const now = new Date()
    const targetMonth = month || now.getMonth() + 1
    const targetYear = year || now.getFullYear()

    const startDateStr = `${targetYear}-${String(targetMonth).padStart(2, '0')}-01`
    const endMonth = targetMonth === 12 ? 1 : targetMonth + 1
    const endYear = targetMonth === 12 ? targetYear + 1 : targetYear
    const endDateStr = `${endYear}-${String(endMonth).padStart(2, '0')}-01`

    const rows = await sql`
        SELECT 
          b.id,
          b.user_id,
          b.category_id,
          c.name AS category_name,
          b.amount,
          b.month,
          b.year,
          b.created_at,
          b.updated_at,
          COALESCE(SUM(t.base_amount_etb), 0) AS spent_amount
        FROM budgets b
        JOIN categories c ON b.category_id = c.id
        LEFT JOIN transactions t ON t.category_id = b.category_id
          AND t.user_id = b.user_id
          AND t.type = 'expense'
          AND t.transaction_date >= ${startDateStr}::date
          AND t.transaction_date < ${endDateStr}::date
        WHERE b.user_id = ${userId}
          AND b.month = ${targetMonth}
          AND b.year = ${targetYear}
        GROUP BY b.id, b.user_id, b.category_id, c.name, b.amount, b.month, b.year, b.created_at, b.updated_at
        ORDER BY c.name ASC
    `

    return rows.map((r) => {
        const amount = parseFloat(r.amount)
        const spentAmount = parseFloat(r.spent_amount)
        const remainingAmount = amount - spentAmount
        const percentageUsed = Math.min(Math.round((spentAmount / amount) * 100), 999)

        return {
            id: r.id,
            userId: r.user_id,
            categoryId: r.category_id,
            category: r.category_name,
            categoryName: r.category_name,
            limit: amount,
            amount: amount,
            spent: spentAmount,
            spentAmount: spentAmount,
            remaining: remainingAmount,
            remainingAmount: remainingAmount,
            percentageUsed,
            isOverBudget: spentAmount > amount,
            month: r.month,
            year: r.year,
            period: 'monthly',
            currency: 'ETB',
            createdAt: r.created_at,
            updatedAt: r.updated_at,
        }
    })
}

/**
 * Upsert or create a budget limit for category
 */
export async function createBudget(userId: string, input: CreateBudgetInput) {
    const amount = input.amount || input.limit || 0
    if (amount <= 0) {
        throw new Error('Budget amount must be greater than zero')
    }

    const now = new Date()
    const month = input.month || now.getMonth() + 1
    const year = input.year || now.getFullYear()

    let categoryId = input.categoryId

    // If category name passed instead of ID, resolve category
    if (!categoryId && input.category) {
        const [cat] = await sql`
            SELECT id FROM categories
            WHERE (LOWER(name) = LOWER(${input.category})) AND (user_id = ${userId} OR user_id IS NULL)
            LIMIT 1
        `
        if (cat) {
            categoryId = cat.id
        }
    }

    if (!categoryId) {
        throw new Error('Valid category is required for budget creation')
    }

    const hasCategoryAccess = await verifyCategoryAccess(categoryId, userId)
    if (!hasCategoryAccess) {
        throw new Error('Category not found or access denied.')
    }

    const [inserted] = await sql`
        INSERT INTO budgets (user_id, category_id, amount, month, year, updated_at)
        VALUES (${userId}, ${categoryId}, ${amount}, ${month}, ${year}, NOW())
        ON CONFLICT (user_id, category_id, month, year)
        DO UPDATE SET 
          amount = EXCLUDED.amount,
          updated_at = NOW()
        RETURNING id, user_id, category_id, amount, month, year, created_at, updated_at
    `

    const [category] = await sql`SELECT name FROM categories WHERE id = ${categoryId}`

    return {
        id: inserted.id,
        category: category?.name || 'General',
        categoryName: category?.name || 'General',
        limit: parseFloat(inserted.amount),
        amount: parseFloat(inserted.amount),
        spent: 0,
        spentAmount: 0,
        period: 'monthly',
        currency: 'ETB',
        month: inserted.month,
        year: inserted.year,
    }
}

/**
 * Update existing budget
 */
export async function updateBudget(userId: string, budgetId: string, input: UpdateBudgetInput) {
    const amount = input.amount || input.limit
    if (amount !== undefined && amount <= 0) {
        throw new Error('Budget amount must be greater than zero')
    }

    const [existing] = await sql`
        SELECT * FROM budgets WHERE id = ${budgetId} AND user_id = ${userId}
    `
    if (!existing) {
        throw new Error('Budget not found or access denied')
    }

    let categoryId = input.categoryId || existing.category_id

    if (input.category && !input.categoryId) {
        const [cat] = await sql`
            SELECT id FROM categories
            WHERE LOWER(name) = LOWER(${input.category}) AND (user_id = ${userId} OR user_id IS NULL)
            LIMIT 1
        `
        if (cat) {
            categoryId = cat.id
        }
    }

    const updateAmount = amount !== undefined ? amount : parseFloat(existing.amount)

    const [updated] = await sql`
        UPDATE budgets
        SET
          category_id = ${categoryId},
          amount = ${updateAmount},
          updated_at = NOW()
        WHERE id = ${budgetId} AND user_id = ${userId}
        RETURNING id, user_id, category_id, amount, month, year, created_at, updated_at
    `

    const [category] = await sql`SELECT name FROM categories WHERE id = ${categoryId}`

    return {
        id: updated.id,
        category: category?.name || 'General',
        categoryName: category?.name || 'General',
        limit: parseFloat(updated.amount),
        amount: parseFloat(updated.amount),
        spent: 0,
        period: 'monthly',
        currency: 'ETB',
        month: updated.month,
        year: updated.year,
    }
}

/**
 * Delete budget
 */
export async function deleteBudget(userId: string, budgetId: string) {
    const [existing] = await sql`
        SELECT id FROM budgets WHERE id = ${budgetId} AND user_id = ${userId}
    `
    if (!existing) {
        throw new Error('Budget not found or access denied')
    }

    await sql`
        DELETE FROM budgets WHERE id = ${budgetId} AND user_id = ${userId}
    `

    return { success: true }
}
