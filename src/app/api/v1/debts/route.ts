import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { getDebts, createDebt } from '@/services/debt-service'

export const GET = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const debts = await getDebts(userId)
        return NextResponse.json({
            success: true,
            data: debts,
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/debts error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch debts'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})

export const POST = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const body = await req.json()
        const result = await createDebt(userId, {
            personName: body.personName,
            amount: parseFloat(body.amount),
            type: body.type,
            accountId: body.accountId,
            dueDate: body.dueDate,
            currency: body.currency,
            notes: body.note || body.notes,
        })

        return NextResponse.json(
            {
                success: true,
                message: 'Debt record created successfully',
                data: result,
            },
            { status: 201 }
        )
    } catch (error: unknown) {
        console.error('API POST /api/v1/debts error:', error)
        const message = error instanceof Error ? error.message : 'Failed to create debt'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
