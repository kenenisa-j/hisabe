import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { getCategories } from '@/services/category-service'

export const GET = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const { searchParams } = new URL(req.url)
        const type = (searchParams.get('type') as 'income' | 'expense') || undefined

        const categories = await getCategories(userId, type)
        return NextResponse.json({
            success: true,
            data: categories,
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/categories error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch categories'
        return NextResponse.json(
            { success: false, error: message },
            { status: 500 }
        )
    }
})

export const POST = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const body = await req.json()
        const { name, type, icon, color } = body

        if (!name || typeof name !== 'string' || !name.trim()) {
            return NextResponse.json(
                { success: false, error: 'Category name is required' },
                { status: 400 }
            )
        }

        const categoryType = type === 'income' ? 'income' : 'expense'
        const cleanName = name.trim()
        const cleanColor = color || (categoryType === 'income' ? '#10B981' : '#EF4444')
        const cleanIcon = icon || (categoryType === 'income' ? 'trending_up' : 'local_offer')

        // Insert custom user category
        const [inserted] = await sql`
            INSERT INTO categories (
                user_id,
                name,
                type,
                icon,
                color,
                is_system
            ) VALUES (
                ${userId},
                ${cleanName},
                ${categoryType},
                ${cleanIcon},
                ${cleanColor},
                FALSE
            )
            RETURNING id, name, type, icon, color, is_system
        `

        return NextResponse.json({
            success: true,
            message: 'Category created successfully',
            data: inserted,
        })
    } catch (error: unknown) {
        console.error('API POST /api/v1/categories error:', error)
        const message = error instanceof Error ? error.message : 'Failed to create category'
        return NextResponse.json(
            { success: false, error: message },
            { status: 500 }
        )
    }
})
