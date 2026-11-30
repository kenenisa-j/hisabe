import { sql } from '@/lib/db'

export interface ReportFilter {
    startDate: string
    endDate: string
}

export interface ReportSummaryData {
    totalIncome: number
    totalExpenses: number
    netSavings: number
    savingsRate: number
    transactionCount: number
    incomeGrowthMoM: number
    expenseGrowthMoM: number
    netSavingsGrowthMoM: number
}

export interface CategoryBreakdownItem {
    category: string
    amount: number
    percentage: number
}

export interface TrendItem {
    label: string
    income: number
    expense: number
}

function calculateGrowth(current: number, previous: number): number {
    if (previous === 0) {
        return current > 0 ? 100 : 0
    }
    const growth = ((current - previous) / Math.abs(previous)) * 100
    return Math.round(growth * 10) / 10
}

export async function getReportSummaryForUser(
    userId: string,
    filter: ReportFilter
): Promise<ReportSummaryData> {
    const { startDate, endDate } = filter

    const start = new Date(startDate)
    const end = new Date(endDate)
    const durationDays = Math.ceil((end.getTime() - start.getTime()) / (1000 * 60 * 60 * 24)) + 1

    const prevEnd = new Date(start)
    prevEnd.setDate(prevEnd.getDate() - 1)
    const prevStart = new Date(prevEnd)
    prevStart.setDate(prevStart.getDate() - durationDays + 1)

    const prevStartStr = prevStart.toISOString().split('T')[0]
    const prevEndStr = prevEnd.toISOString().split('T')[0]

    const [currentSummary] = await sql`
        SELECT
          COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
          COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expenses,
          COUNT(id) AS transaction_count
        FROM transactions
        WHERE user_id = ${userId}
          AND type IN ('income', 'expense')
          AND transaction_date >= ${startDate}::date
          AND transaction_date <= ${endDate}::date
    `

    const [prevSummary] = await sql`
        SELECT
          COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
          COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expenses
        FROM transactions
        WHERE user_id = ${userId}
          AND type IN ('income', 'expense')
          AND transaction_date >= ${prevStartStr}::date
          AND transaction_date <= ${prevEndStr}::date
    `

    const totalIncome = parseFloat(currentSummary?.total_income || '0')
    const totalExpenses = parseFloat(currentSummary?.total_expenses || '0')
    const netSavings = totalIncome - totalExpenses
    const savingsRate = totalIncome > 0 ? (netSavings / totalIncome) * 100 : 0

    const prevTotalIncome = parseFloat(prevSummary?.total_income || '0')
    const prevTotalExpenses = parseFloat(prevSummary?.total_expenses || '0')
    const prevNetSavings = prevTotalIncome - prevTotalExpenses

    const incomeGrowthMoM = calculateGrowth(totalIncome, prevTotalIncome)
    const expenseGrowthMoM = calculateGrowth(totalExpenses, prevTotalExpenses)
    const netSavingsGrowthMoM = calculateGrowth(netSavings, prevNetSavings)

    return {
        totalIncome,
        totalExpenses,
        netSavings,
        savingsRate: Math.max(0, Math.round(savingsRate * 10) / 10),
        transactionCount: parseInt(currentSummary?.transaction_count || '0', 10),
        incomeGrowthMoM,
        expenseGrowthMoM,
        netSavingsGrowthMoM,
    }
}

export async function getCategoryBreakdownForUser(
    userId: string,
    filter: ReportFilter
): Promise<CategoryBreakdownItem[]> {
    const { startDate, endDate } = filter

    const rows = await sql`
        SELECT
          COALESCE(c.name, 'Other') AS category_name,
          COALESCE(SUM(t.amount), 0) AS total_amount
        FROM transactions t
        LEFT JOIN categories c ON t.category_id = c.id
        WHERE t.user_id = ${userId}
          AND t.type = 'expense'
          AND t.transaction_date >= ${startDate}::date
          AND t.transaction_date <= ${endDate}::date
        GROUP BY c.name
        ORDER BY total_amount DESC
    `

    const totalExpense = rows.reduce((sum, r) => sum + parseFloat(r.total_amount || '0'), 0)

    return rows.map((r) => {
        const amount = parseFloat(r.total_amount || '0')
        const percentage = totalExpense > 0 ? Math.round((amount / totalExpense) * 1000) / 10 : 0
        return {
            category: r.category_name,
            amount,
            percentage,
        }
    })
}

export async function getTrendPointsForUser(
    userId: string,
    filter: ReportFilter
): Promise<TrendItem[]> {
    const { startDate, endDate } = filter

    const rows = await sql`
        SELECT
          transaction_date::text AS date,
          COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS income,
          COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS expenses
        FROM transactions
        WHERE user_id = ${userId}
          AND type IN ('income', 'expense')
          AND transaction_date >= ${startDate}::date
          AND transaction_date <= ${endDate}::date
        GROUP BY transaction_date
        ORDER BY transaction_date ASC
    `

    return rows.map((r) => ({
        label: r.date,
        income: parseFloat(r.income || '0'),
        expense: parseFloat(r.expenses || '0'),
    }))
}
