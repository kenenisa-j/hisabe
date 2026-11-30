import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { getBudgetsWithProgress, createBudget } from '@/services/budget-service'

export const GET = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const { searchParams } = new URL(req.url)
        const month = searchParams.get('month') ? parseInt(searchParams.get('month')!, 10) : undefined
        const year = searchParams.get('year') ? parseInt(searchParams.get('year')!, 10) : undefined

        const budgets = await getBudgetsWithProgress(userId, month, year)

        return NextResponse.json({
            success: true,
            data: budgets,
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/budgets error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch budgets'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})

export const POST = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const body = await req.json()
        const result = await createBudget(userId, {
            categoryId: body.categoryId,
            category: body.category,
            amount: body.amount !== undefined ? parseFloat(body.amount) : undefined,
            limit: body.limit !== undefined ? parseFloat(body.limit) : undefined,
            month: body.month ? parseInt(body.month, 10) : undefined,
            year: body.year ? parseInt(body.year, 10) : undefined,
            period: body.period,
        })

        return NextResponse.json(
            {
                success: true,
                message: 'Budget limit set successfully',
                data: result,
            },
            { status: 201 }
        )
    } catch (error: unknown) {
        console.error('API POST /api/v1/budgets error:', error)
        const message = error instanceof Error ? error.message : 'Failed to create budget'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
