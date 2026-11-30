import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { updateBudget, deleteBudget } from '@/services/budget-service'

export const PUT = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const budgetId = params?.id as string
        if (!budgetId) {
            return NextResponse.json({ success: false, error: 'Budget ID is required' }, { status: 400 })
        }

        const body = await req.json()
        const result = await updateBudget(userId, budgetId, {
            categoryId: body.categoryId,
            category: body.category,
            amount: body.amount !== undefined ? parseFloat(body.amount) : undefined,
            limit: body.limit !== undefined ? parseFloat(body.limit) : undefined,
            month: body.month ? parseInt(body.month, 10) : undefined,
            year: body.year ? parseInt(body.year, 10) : undefined,
            period: body.period,
        })

        return NextResponse.json({
            success: true,
            message: 'Budget updated successfully',
            data: result,
        })
    } catch (error: unknown) {
        console.error('API PUT /api/v1/budgets/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to update budget'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})

export const DELETE = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const budgetId = params?.id as string
        if (!budgetId) {
            return NextResponse.json({ success: false, error: 'Budget ID is required' }, { status: 400 })
        }

        await deleteBudget(userId, budgetId)

        return NextResponse.json({
            success: true,
            message: 'Budget deleted successfully',
        })
    } catch (error: unknown) {
        console.error('API DELETE /api/v1/budgets/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to delete budget'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
