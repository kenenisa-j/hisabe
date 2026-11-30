import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { repayDebt } from '@/services/debt-service'

export const POST = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const debtId = params?.id as string
        if (!debtId) {
            return NextResponse.json({ success: false, error: 'Debt ID is required' }, { status: 400 })
        }

        const body = await req.json()
        const amount = parseFloat(body.amount)
        const accountId = body.accountId

        if (!accountId) {
            return NextResponse.json({ success: false, error: 'Account ID is required for repayment' }, { status: 400 })
        }
        if (!amount || amount <= 0) {
            return NextResponse.json({ success: false, error: 'Repayment amount must be greater than zero' }, { status: 400 })
        }

        const result = await repayDebt(userId, debtId, {
            accountId,
            amount,
            note: body.note,
        })

        return NextResponse.json({
            success: true,
            message: 'Repayment recorded successfully',
            data: result,
        })
    } catch (error: unknown) {
        console.error('API POST /api/v1/debts/[id]/repay error:', error)
        const message = error instanceof Error ? error.message : 'Failed to record repayment'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
