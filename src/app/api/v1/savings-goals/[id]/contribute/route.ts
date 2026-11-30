import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { contributeToGoal } from '@/services/savings-goal-service'

export const POST = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const goalId = params?.id as string
        if (!goalId) {
            return NextResponse.json({ success: false, error: 'Goal ID is required' }, { status: 400 })
        }

        const body = await req.json()
        const amount = parseFloat(body.amount)
        const accountId = body.accountId

        if (!accountId) {
            return NextResponse.json({ success: false, error: 'Source account ID is required' }, { status: 400 })
        }
        if (!amount || amount <= 0) {
            return NextResponse.json({ success: false, error: 'Contribution amount must be greater than zero' }, { status: 400 })
        }

        const result = await contributeToGoal(userId, goalId, {
            accountId,
            amount,
            note: body.note,
        })

        return NextResponse.json({
            success: true,
            message: 'Contribution deposited successfully',
            data: result,
        })
    } catch (error: unknown) {
        console.error('API POST /api/v1/savings-goals/[id]/contribute error:', error)
        const message = error instanceof Error ? error.message : 'Failed to contribute to savings goal'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
