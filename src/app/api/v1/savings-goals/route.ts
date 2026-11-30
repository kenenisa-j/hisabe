import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { getSavingsGoals, createSavingsGoal } from '@/services/savings-goal-service'

export const GET = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const goals = await getSavingsGoals(userId)
        return NextResponse.json({
            success: true,
            data: goals,
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/savings-goals error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch savings goals'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})

export const POST = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const body = await req.json()
        const result = await createSavingsGoal(userId, {
            title: body.title,
            name: body.name,
            targetAmount: body.targetAmount !== undefined ? parseFloat(body.targetAmount) : undefined,
            target_amount: body.target_amount !== undefined ? parseFloat(body.target_amount) : undefined,
            targetDate: body.targetDate || body.target_date,
            note: body.note || body.description,
            currency: body.currency,
        })

        return NextResponse.json(
            {
                success: true,
                message: 'Savings goal created successfully',
                data: result,
            },
            { status: 201 }
        )
    } catch (error: unknown) {
        console.error('API POST /api/v1/savings-goals error:', error)
        const message = error instanceof Error ? error.message : 'Failed to create savings goal'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
