import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { sql } from '@/lib/db'

export const DELETE = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        await sql`DELETE FROM transactions WHERE user_id = ${userId}`
        await sql`DELETE FROM transfers WHERE user_id = ${userId}`
        await sql`DELETE FROM budgets WHERE user_id = ${userId}`
        await sql`DELETE FROM savings_goals WHERE user_id = ${userId}`
        await sql`DELETE FROM debts WHERE user_id = ${userId}`
        await sql`DELETE FROM recurring_transactions WHERE user_id = ${userId}`
        await sql`DELETE FROM assets WHERE user_id = ${userId}`
        await sql`DELETE FROM net_worth_snapshots WHERE user_id = ${userId}`
        await sql`DELETE FROM categories WHERE user_id = ${userId}`
        await sql`DELETE FROM accounts WHERE user_id = ${userId}`
        await sql`DELETE FROM user_settings WHERE user_id = ${userId}`
        await sql`DELETE FROM auth_identity_mappings WHERE canonical_user_id = ${userId} OR firebase_uid = ${userId}`
        await sql`DELETE FROM profiles WHERE id = ${userId}`

        return NextResponse.json({
            success: true,
            message: 'All personal financial data deleted successfully.',
        })
    } catch (error: unknown) {
        console.error('API DELETE /api/v1/auth/account error:', error)
        const message = error instanceof Error ? error.message : 'Failed to delete account data'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})
