import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { sql } from '@/lib/db'
import { ensureTablesExist } from '@/lib/db/init-db'

// Generate human-friendly reference ID: HSB-FB-XXXXX
function generateReferenceId(): string {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
    let rand = ''
    for (let i = 0; i < 5; i++) {
        rand += chars.charAt(Math.floor(Math.random() * chars.length))
    }
    return `HSB-FB-${rand}`
}

export const POST = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        await ensureTablesExist()

        const body = await req.json()
        const { category, subject, description, rating, attachmentData } = body

        if (!category || typeof category !== 'string' || !category.trim()) {
            return NextResponse.json(
                { success: false, error: 'Category is required' },
                { status: 400 }
            )
        }

        if (!subject || typeof subject !== 'string' || !subject.trim()) {
            return NextResponse.json(
                { success: false, error: 'Subject is required' },
                { status: 400 }
            )
        }

        if (!description || typeof description !== 'string' || !description.trim()) {
            return NextResponse.json(
                { success: false, error: 'Description is required' },
                { status: 400 }
            )
        }

        const cleanCategory = category.trim()
        const cleanSubject = subject.trim()
        const cleanDescription = description.trim()
        const parsedRating = typeof rating === 'number' && rating >= 1 && rating <= 5 ? Math.round(rating) : null
        const cleanAttachment = typeof attachmentData === 'string' && attachmentData.trim() ? attachmentData.trim() : null

        // Prevent accidental duplicate submission within 30 seconds with identical subject & description
        const existingRecent = await sql`
            SELECT id, reference_id FROM user_feedback
            WHERE user_id = ${userId}
              AND subject = ${cleanSubject}
              AND description = ${cleanDescription}
              AND created_at > NOW() - INTERVAL '30 seconds'
            LIMIT 1
        `

        if (existingRecent && existingRecent.length > 0) {
            return NextResponse.json({
                success: true,
                message: 'Feedback received previously.',
                data: {
                    referenceId: existingRecent[0].reference_id,
                },
            })
        }

        const referenceId = generateReferenceId()

        const [inserted] = await sql`
            INSERT INTO user_feedback (
                reference_id,
                user_id,
                category,
                subject,
                description,
                rating,
                attachment_data,
                status
            ) VALUES (
                ${referenceId},
                ${userId},
                ${cleanCategory},
                ${cleanSubject},
                ${cleanDescription},
                ${parsedRating},
                ${cleanAttachment},
                'New'
            )
            RETURNING id, reference_id, category, subject, description, rating, status, created_at
        `

        return NextResponse.json({
            success: true,
            message: 'Thank you for your feedback! It helps us build a better HISABE.',
            data: {
                referenceId: inserted.reference_id,
                status: inserted.status,
                createdAt: inserted.created_at,
            },
        })
    } catch (error: unknown) {
        console.error('API POST /api/v1/feedback error:', error)
        const message = error instanceof Error ? error.message : 'Failed to submit feedback'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})

export const GET = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        await ensureTablesExist()

        const url = new URL(req.url)
        const categoryFilter = url.searchParams.get('category')

        let rows
        if (categoryFilter && categoryFilter !== 'All') {
            rows = await sql`
                SELECT id, reference_id, category, subject, description, rating, status, admin_response, created_at
                FROM user_feedback
                WHERE user_id = ${userId} AND category = ${categoryFilter}
                ORDER BY created_at DESC
                LIMIT 50
            `
        } else {
            rows = await sql`
                SELECT id, reference_id, category, subject, description, rating, status, admin_response, created_at
                FROM user_feedback
                WHERE user_id = ${userId}
                ORDER BY created_at DESC
                LIMIT 50
            `
        }

        return NextResponse.json({
            success: true,
            data: rows,
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/feedback error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch feedback'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})
