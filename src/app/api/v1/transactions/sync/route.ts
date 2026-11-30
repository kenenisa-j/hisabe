import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { createTransaction } from '@/services/transaction-service'
import { sql } from '@/lib/db'

export interface SyncTransactionItem {
    accountId: string
    amount: number
    type: 'income' | 'expense' | 'transfer'
    category?: string | null
    categoryId?: string | null
    date?: string
    transactionDate?: string
    description?: string | null
    note?: string | null
    reference?: string | null
    bankCode?: string | null
}

export const POST = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const body = await req.json()
        const rawItems: SyncTransactionItem[] = Array.isArray(body)
            ? body
            : Array.isArray(body.transactions)
            ? body.transactions
            : [body]

        if (rawItems.length === 0) {
            return NextResponse.json(
                { success: false, error: 'No transaction items provided for synchronization' },
                { status: 400 }
            )
        }

        const insertedList = []
        const errors = []

        for (const item of rawItems) {
            try {
                let categoryId: string | null = null
                const rawCat = item.categoryId || item.category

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

                const desc = item.description || item.note || null
                const fullDesc = item.reference
                    ? (desc ? `${desc} | Ref: ${item.reference}` : `Ref: ${item.reference}`)
                    : desc

                const txResult = await createTransaction(userId, {
                    accountId: item.accountId,
                    categoryId: categoryId,
                    amount: typeof item.amount === 'number' ? item.amount : parseFloat(item.amount),
                    type: item.type,
                    description: fullDesc,
                    transactionDate: (item.transactionDate || item.date || new Date().toISOString()).split('T')[0],
                })

                insertedList.push(txResult)
            } catch (err: unknown) {
                const msg = err instanceof Error ? err.message : 'Unknown item error'
                errors.push({ item, error: msg })
            }
        }

        return NextResponse.json(
            {
                success: insertedList.length > 0,
                syncedCount: insertedList.length,
                failedCount: errors.length,
                data: insertedList,
                errors: errors.length > 0 ? errors : undefined,
            },
            { status: insertedList.length > 0 ? 201 : 400 }
        )
    } catch (error: unknown) {
        console.error('API POST /api/v1/transactions/sync error:', error)
        const message = error instanceof Error ? error.message : 'Failed to sync transactions'
        return NextResponse.json(
            { success: false, error: message },
            { status: 500 }
        )
    }
})
