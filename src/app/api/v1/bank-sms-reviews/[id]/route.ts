import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { sql } from '@/lib/db'
import { ensureTablesExist } from '@/lib/db/init-db'

export const PATCH = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        await ensureTablesExist()
        const id = Array.isArray(params?.id) ? params?.id[0] : params?.id
        if (!id) {
            return NextResponse.json({ success: false, error: 'Review ID is required' }, { status: 400 })
        }

        const body = await req.json()
        const reviewStatus = body.reviewStatus || body.review_status || null
        const matchedAccountId = body.matchedAccountId || body.matched_account_id || null
        const linkedTransactionId = body.linkedTransactionId || body.linked_transaction_id || null

        const [row] = await sql`
            UPDATE bank_sms_reviews
            SET
                review_status = COALESCE(${reviewStatus}, review_status),
                matched_account_id = COALESCE(${matchedAccountId}, matched_account_id),
                linked_transaction_id = COALESCE(${linkedTransactionId}, linked_transaction_id),
                updated_at = NOW()
            WHERE id = ${id}::uuid AND user_id = ${userId}
            RETURNING *
        `

        if (!row) {
            return NextResponse.json({ success: false, error: 'Review item not found' }, { status: 404 })
        }

        return NextResponse.json({ success: true, data: row })
    } catch (error: unknown) {
        console.error('API PATCH /api/v1/bank-sms-reviews/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to update bank SMS review'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
