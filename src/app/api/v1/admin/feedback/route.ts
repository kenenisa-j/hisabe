import { NextRequest, NextResponse } from 'next/server'
import { sql } from '@/lib/db'
import { ensureTablesExist } from '@/lib/db/init-db'

// GET /api/v1/admin/feedback - Retrieve all feedback across all users
export async function GET(req: NextRequest) {
    try {
        await ensureTablesExist()

        const url = new URL(req.url)
        const status = url.searchParams.get('status')
        const category = url.searchParams.get('category')

        let rows
        if (status && status !== 'All' && category && category !== 'All') {
            rows = await sql`
                SELECT id, reference_id, user_id, category, subject, description, rating, attachment_data, status, admin_response, created_at, updated_at
                FROM user_feedback
                WHERE status = ${status} AND category = ${category}
                ORDER BY created_at DESC
                LIMIT 100
            `
        } else if (status && status !== 'All') {
            rows = await sql`
                SELECT id, reference_id, user_id, category, subject, description, rating, attachment_data, status, admin_response, created_at, updated_at
                FROM user_feedback
                WHERE status = ${status}
                ORDER BY created_at DESC
                LIMIT 100
            `
        } else if (category && category !== 'All') {
            rows = await sql`
                SELECT id, reference_id, user_id, category, subject, description, rating, attachment_data, status, admin_response, created_at, updated_at
                FROM user_feedback
                WHERE category = ${category}
                ORDER BY created_at DESC
                LIMIT 100
            `
        } else {
            rows = await sql`
                SELECT id, reference_id, user_id, category, subject, description, rating, attachment_data, status, admin_response, created_at, updated_at
                FROM user_feedback
                ORDER BY created_at DESC
                LIMIT 100
            `
        }

        const counts = await sql`
            SELECT 
                COUNT(*)::int as total,
                COUNT(*) FILTER (WHERE status = 'New')::int as new_count,
                COUNT(*) FILTER (WHERE status = 'In Review')::int as in_review_count,
                COUNT(*) FILTER (WHERE status = 'Resolved')::int as resolved_count,
                COALESCE(ROUND(AVG(rating) FILTER (WHERE rating IS NOT NULL), 1), 0) as avg_rating
            FROM user_feedback
        `

        return NextResponse.json({
            success: true,
            data: rows,
            stats: counts[0] || { total: 0, new_count: 0, in_review_count: 0, resolved_count: 0, avg_rating: 0 },
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/admin/feedback error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch admin feedback'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
}

// PATCH /api/v1/admin/feedback - Update feedback status and reply
export async function PATCH(req: NextRequest) {
    try {
        await ensureTablesExist()

        const body = await req.json()
        const { id, status, adminResponse } = body

        if (!id) {
            return NextResponse.json({ success: false, error: 'Feedback ID is required' }, { status: 400 })
        }

        const cleanStatus = status || 'In Review'
        const cleanResponse = adminResponse !== undefined ? adminResponse.trim() : null

        const [updated] = await sql`
            UPDATE user_feedback
            SET 
                status = ${cleanStatus},
                admin_response = COALESCE(${cleanResponse}, admin_response),
                updated_at = NOW()
            WHERE id = ${id}
            RETURNING id, reference_id, user_id, status, admin_response, updated_at
        `

        if (!updated) {
            return NextResponse.json({ success: false, error: 'Feedback not found' }, { status: 404 })
        }

        return NextResponse.json({
            success: true,
            message: 'Feedback updated successfully',
            data: updated,
        })
    } catch (error: unknown) {
        console.error('API PATCH /api/v1/admin/feedback error:', error)
        const message = error instanceof Error ? error.message : 'Failed to update feedback'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
}
