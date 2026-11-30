import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import {
    getReportSummaryForUser,
    getCategoryBreakdownForUser,
    getTrendPointsForUser,
} from '@/services/report-service'

export const GET = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const { searchParams } = new URL(req.url)

        const now = new Date()
        const defaultStart = new Date(now.getFullYear(), now.getMonth(), 1).toISOString().split('T')[0]
        const defaultEnd = new Date(now.getFullYear(), now.getMonth() + 1, 0).toISOString().split('T')[0]

        const filter = {
            startDate: searchParams.get('startDate') || defaultStart,
            endDate: searchParams.get('endDate') || defaultEnd,
        }

        const summary = await getReportSummaryForUser(userId, filter)
        const categories = await getCategoryBreakdownForUser(userId, filter)
        const trends = await getTrendPointsForUser(userId, filter)

        return NextResponse.json({
            success: true,
            data: {
                totalIncome: summary.totalIncome,
                totalExpense: summary.totalExpenses,
                netSavings: summary.netSavings,
                savingsRate: summary.savingsRate,
                currency: 'ETB',
                categoryBreakdown: categories,
                trends: trends,
                incomeGrowthMoM: summary.incomeGrowthMoM,
                expenseGrowthMoM: summary.expenseGrowthMoM,
                netSavingsGrowthMoM: summary.netSavingsGrowthMoM,
            },
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/reports error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch financial reports'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})
