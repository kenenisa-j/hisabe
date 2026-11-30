import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { getDashboardMetrics } from '@/services/dashboard-service'

export const GET = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const metrics = await getDashboardMetrics(userId)

        return NextResponse.json({
            success: true,
            data: {
                totalBalance: metrics.totalBalanceEtb,
                totalIncome: metrics.monthlyIncomeEtb,
                totalExpense: metrics.monthlyExpenseEtb,
                totalSavings: metrics.netSavingsEtb,
                incomeChangePercent: metrics.incomeChangePercent,
                expenseChangePercent: metrics.expenseChangePercent,
            },
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/reports/summary error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch financial summary'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})
