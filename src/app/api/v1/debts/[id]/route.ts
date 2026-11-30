import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { getDebtById, deleteDebt } from '@/services/debt-service'

export const GET = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const debtId = params?.id as string
        if (!debtId) {
            return NextResponse.json({ success: false, error: 'Debt ID is required' }, { status: 400 })
        }

        const debt = await getDebtById(userId, debtId)
        if (!debt) {
            return NextResponse.json({ success: false, error: 'Debt not found' }, { status: 404 })
        }

        return NextResponse.json({
            success: true,
            data: debt,
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/debts/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch debt'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})

export const DELETE = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const debtId = params?.id as string
        if (!debtId) {
            return NextResponse.json({ success: false, error: 'Debt ID is required' }, { status: 400 })
        }

        await deleteDebt(userId, debtId)

        return NextResponse.json({
            success: true,
            message: 'Debt deleted successfully',
        })
    } catch (error: unknown) {
        console.error('API DELETE /api/v1/debts/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to delete debt'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
