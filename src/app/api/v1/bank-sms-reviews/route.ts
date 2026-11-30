import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { sql } from '@/lib/db'
import { ensureTablesExist } from '@/lib/db/init-db'

export const GET = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        await ensureTablesExist()
        const { searchParams } = new URL(req.url)
        const status = searchParams.get('status')

        const rows = status
            ? await sql`
                SELECT * FROM bank_sms_reviews
                WHERE user_id = ${userId} AND review_status = ${status}
                ORDER BY transaction_date DESC NULLS LAST, created_at DESC
              `
            : await sql`
                SELECT * FROM bank_sms_reviews
                WHERE user_id = ${userId}
                ORDER BY transaction_date DESC NULLS LAST, created_at DESC
              `

        return NextResponse.json({ success: true, data: rows })
    } catch (error: unknown) {
        console.error('API GET /api/v1/bank-sms-reviews error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch bank SMS reviews'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})

export const POST = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        await ensureTablesExist()
        const body = await req.json()
        const fingerprint = String(body.fingerprint || '').trim()
        if (!fingerprint) {
            return NextResponse.json(
                { success: false, error: 'fingerprint is required' },
                { status: 400 }
            )
        }

        const [row] = await sql`
            INSERT INTO bank_sms_reviews (
                user_id,
                fingerprint,
                bank_code,
                bank_name,
                account_suffix,
                matched_account_id,
                amount,
                currency,
                direction,
                transaction_date,
                transaction_reference,
                sender_or_counterparty,
                review_status,
                confidence_score,
                is_duplicate_candidate,
                duplicate_match_id,
                raw_message_hash,
                linked_transaction_id,
                updated_at
            ) VALUES (
                ${userId},
                ${fingerprint},
                ${body.bankCode || body.bank_code || null},
                ${body.bankName || body.bank_name || null},
                ${body.accountSuffix || body.account_suffix || null},
                ${body.matchedAccountId || body.matched_account_id || null},
                ${body.amount != null ? Number(body.amount) : null},
                ${body.currency || 'ETB'},
                ${body.direction || null},
                ${body.transactionDate || body.transaction_date || null},
                ${body.transactionReference || body.transaction_reference || null},
                ${body.senderOrCounterparty || body.sender_or_counterparty || null},
                ${body.reviewStatus || body.review_status || 'needs_review'},
                ${body.confidenceScore != null ? Number(body.confidenceScore) : 0},
                ${Boolean(body.isDuplicateCandidate ?? body.is_duplicate_candidate ?? false)},
                ${body.duplicateMatchId || body.duplicate_match_id || null},
                ${body.rawMessageHash || body.raw_message_hash || null},
                ${body.linkedTransactionId || body.linked_transaction_id || null},
                NOW()
            )
            ON CONFLICT (user_id, fingerprint) DO UPDATE SET
                matched_account_id = COALESCE(EXCLUDED.matched_account_id, bank_sms_reviews.matched_account_id),
                review_status = CASE
                    WHEN bank_sms_reviews.review_status IN ('confirmed', 'rejected') THEN bank_sms_reviews.review_status
                    ELSE EXCLUDED.review_status
                END,
                linked_transaction_id = COALESCE(EXCLUDED.linked_transaction_id, bank_sms_reviews.linked_transaction_id),
                updated_at = NOW()
            RETURNING *
        `

        return NextResponse.json({ success: true, data: row }, { status: 201 })
    } catch (error: unknown) {
        console.error('API POST /api/v1/bank-sms-reviews error:', error)
        const message = error instanceof Error ? error.message : 'Failed to save bank SMS review'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
