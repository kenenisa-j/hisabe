import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { getDashboardNotifications } from '@/services/dashboard-service'

export const GET = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const notifications = await getDashboardNotifications(userId)
        return NextResponse.json({
            success: true,
            data: notifications,
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/notifications error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch notifications'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})
