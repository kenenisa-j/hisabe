import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import {
    getTransactionById,
    updateTransaction,
    deleteTransaction,
} from '@/services/transaction-service'
import { sql } from '@/lib/db'

export const GET = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const transactionId = params?.id as string
        if (!transactionId) {
            return NextResponse.json({ success: false, error: 'Transaction ID is required' }, { status: 400 })
        }

        const transaction = await getTransactionById(userId, transactionId)
        if (!transaction) {
            return NextResponse.json({ success: false, error: 'Transaction not found' }, { status: 404 })
        }

        return NextResponse.json({
            success: true,
            data: transaction,
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/transactions/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch transaction'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})

export const PUT = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const transactionId = params?.id as string
        if (!transactionId) {
            return NextResponse.json({ success: false, error: 'Transaction ID is required' }, { status: 400 })
        }

        const body = await req.json()
        let categoryId: string | null = null
        const rawCat = body.categoryId || body.category

        if (rawCat) {
            const isUuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(rawCat)
            if (isUuid) {
                categoryId = rawCat
            } else {
                const [catRow] = await sql`
                    SELECT id FROM categories 
                    WHERE LOWER(name) = LOWER(${rawCat}) AND (user_id = ${userId} OR user_id IS NULL)
                    LIMIT 1
                `
                if (catRow) {
                    categoryId = catRow.id
                }
            }
        }

        const result = await updateTransaction(userId, transactionId, {
            accountId: body.accountId,
            categoryId: categoryId,
            amount: parseFloat(body.amount),
            type: body.type,
            description: body.description || body.note || null,
            transactionDate: (body.transactionDate || body.date || new Date().toISOString()).split('T')[0],
        })

        const updated = await getTransactionById(userId, transactionId)

        return NextResponse.json({
            success: true,
            message: 'Transaction updated successfully',
            data: updated || result,
        })
    } catch (error: unknown) {
        console.error('API PUT /api/v1/transactions/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to update transaction'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})

export const DELETE = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const transactionId = params?.id as string
        if (!transactionId) {
            return NextResponse.json({ success: false, error: 'Transaction ID is required' }, { status: 400 })
        }

        await deleteTransaction(userId, transactionId)

        return NextResponse.json({
            success: true,
            message: 'Transaction deleted and balance reverted successfully',
        })
    } catch (error: unknown) {
        console.error('API DELETE /api/v1/transactions/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to delete transaction'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
