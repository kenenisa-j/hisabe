import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { sql } from '@/lib/db'
import { ensureTablesExist } from '@/lib/db/init-db'
import { adminAuth } from '@/lib/firebase/admin'

export const GET = withApiAuth(async (req: NextRequest, { userId, firebaseUid }: AuthenticatedContext) => {
    try {
        await ensureTablesExist()

        // Fetch settings from database
        const rows = await sql`
            SELECT * FROM user_settings WHERE user_id = ${userId}
        `

        let name = ''
        let email = ''
        let phoneNumber: string | null = null

        // Try getting name/email/phone from Firebase Admin
        let photoUrl: string | null = null
        if (firebaseUid) {
            try {
                const fbUser = await adminAuth.getUser(firebaseUid)
                name = fbUser.displayName || fbUser.email?.split('@')[0] || 'User'
                email = fbUser.email || ''
                phoneNumber = fbUser.phoneNumber || null
                photoUrl = fbUser.photoURL || null
            } catch (_) {}
        }

        const settings = rows[0] || {}

        return NextResponse.json({
            success: true,
            data: {
                id: userId,
                name: name || 'User',
                email: email,
                phoneNumber: phoneNumber,
                photoUrl: photoUrl || settings.avatar_url || null,
                currency: (settings.default_currency && settings.default_currency !== 'SAR') ? settings.default_currency : 'ETB',
                calendarType: settings.calendar_type || 'gregorian',
                language: settings.language || 'en',
                theme: settings.theme || 'light',
            },
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/auth/profile error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch user profile'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})

export const PUT = withApiAuth(async (req: NextRequest, { userId, firebaseUid }: AuthenticatedContext) => {
    try {
        await ensureTablesExist()
        const body = await req.json()
        const { name, currency, phoneNumber, photoUrl } = body

        if (firebaseUid && (name || photoUrl)) {
            try {
                await adminAuth.updateUser(firebaseUid, {
                    ...(name ? { displayName: name } : {}),
                    ...(phoneNumber ? { phoneNumber } : {}),
                    ...(photoUrl ? { photoURL: photoUrl } : {}),
                })
            } catch (_) {}
        }

        if (currency) {
            await sql`
                INSERT INTO user_settings (user_id, default_currency, updated_at)
                VALUES (${userId}, ${currency}, NOW())
                ON CONFLICT (user_id) DO UPDATE SET
                  default_currency = EXCLUDED.default_currency,
                  updated_at = NOW()
            `
        }

        return NextResponse.json({
            success: true,
            message: 'Profile updated successfully',
            data: {
                id: userId,
                name: name || 'User',
                currency: currency || 'ETB',
                phoneNumber: phoneNumber,
            },
        })
    } catch (error: unknown) {
        console.error('API PUT /api/v1/auth/profile error:', error)
        const message = error instanceof Error ? error.message : 'Failed to update profile'
        return NextResponse.json({ success: false, error: message }, { status: 400 })
    }
})
