import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import {
    getSavingsGoalById,
    updateSavingsGoal,
    deleteSavingsGoal,
} from '@/services/savings-goal-service'

export const GET = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const goalId = params?.id as string
        if (!goalId) {
            return NextResponse.json({ success: false, error: 'Goal ID is required' }, { status: 400 })
        }

        const goal = await getSavingsGoalById(userId, goalId)
        if (!goal) {
            return NextResponse.json({ success: false, error: 'Savings goal not found' }, { status: 404 })
        }

        return NextResponse.json({
            success: true,
            data: goal,
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/savings-goals/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch savings goal'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})

export const PUT = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const goalId = params?.id as string
        if (!goalId) {
            return NextResponse.json({ success: false, error: 'Goal ID is required' }, { status: 400 })
        }

        const body = await req.json()
        const result = await updateSavingsGoal(userId, goalId, {
            title: body.title,
            name: body.name,
            targetAmount: body.targetAmount !== undefined ? parseFloat(body.targetAmount) : undefined,
            target_amount: body.target_amount !== undefined ? parseFloat(body.target_amount) : undefined,
            targetDate: body.targetDate || body.target_date,
            note: body.note || body.description,
        })

        return NextResponse.json({
            success: true,
            message: 'Savings goal updated successfully',
            data: result,
        })
    } catch (error: unknown) {
        console.error('API PUT /api/v1/savings-goals/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to update savings goal'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})

export const DELETE = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const goalId = params?.id as string
        if (!goalId) {
            return NextResponse.json({ success: false, error: 'Goal ID is required' }, { status: 400 })
        }

        await deleteSavingsGoal(userId, goalId)

        return NextResponse.json({
            success: true,
            message: 'Savings goal deleted successfully',
        })
    } catch (error: unknown) {
        console.error('API DELETE /api/v1/savings-goals/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to delete savings goal'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
