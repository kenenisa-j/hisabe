import { NextResponse } from 'next/server'
import { withApiAuth } from '@/lib/api-auth'

export const POST = withApiAuth(async () => {
    return NextResponse.json({
        success: true,
        message: 'Logged out successfully',
    })
})
