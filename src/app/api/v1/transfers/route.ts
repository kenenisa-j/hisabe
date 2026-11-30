import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { executeTransfer } from '@/services/transfer-service'

export const POST = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const body = await req.json()
        const result = await executeTransfer(userId, {
            fromAccountId: body.fromAccountId || body.from_account_id || body.sourceAccountId,
            toAccountId: body.toAccountId || body.to_account_id || body.destinationAccountId,
            amount: parseFloat(body.amount),
            fee: body.fee ? parseFloat(body.fee) : 0,
            transferDate: body.transferDate || body.transfer_date || body.date,
            description: body.description || body.note,
        })

        return NextResponse.json(
            {
                success: true,
                message: 'Transfer completed successfully',
                data: result,
            },
            { status: 201 }
        )
    } catch (error: unknown) {
        console.error('API POST /api/v1/transfers error:', error)
        const message = error instanceof Error ? error.message : 'Failed to complete transfer'
        return NextResponse.json(
            { success: false, error: message },
            { status: 400 }
        )
    }
})
