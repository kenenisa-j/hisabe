import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { getAccountById, updateAccount, deleteAccount } from '@/services/account-service'

export const GET = withApiAuth(async (_req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const accountId = params?.id as string
        if (!accountId) {
            return NextResponse.json(
                { success: false, error: 'Account ID is required' },
                { status: 400 }
            )
        }

        const account = await getAccountById(userId, accountId)
        if (!account) {
            return NextResponse.json(
                { success: false, error: 'Account not found or access denied' },
                { status: 404 }
            )
        }

        return NextResponse.json({
            success: true,
            data: account,
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/accounts/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to fetch account'
        return NextResponse.json(
            { success: false, error: message },
            { status: 500 }
        )
    }
})

export const PUT = withApiAuth(async (req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const accountId = params?.id as string
        if (!accountId) {
            return NextResponse.json(
                { success: false, error: 'Account ID is required' },
                { status: 400 }
            )
        }

        const body = await req.json()
        const updated = await updateAccount(userId, accountId, {
            name: body.name,
            type: body.type,
            currency: body.currency,
            isArchived: body.isArchived ?? body.is_archived,
        })

        return NextResponse.json({
            success: true,
            data: updated,
        })
    } catch (error: unknown) {
        console.error('API PUT /api/v1/accounts/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to update account'
        return NextResponse.json(
            { success: false, error: message },
            { status: 400 }
        )
    }
})

export const PATCH = PUT

export const DELETE = withApiAuth(async (_req: NextRequest, { userId, params }: AuthenticatedContext) => {
    try {
        const accountId = params?.id as string
        if (!accountId) {
            return NextResponse.json(
                { success: false, error: 'Account ID is required' },
                { status: 400 }
            )
        }

        await deleteAccount(userId, accountId)
        return NextResponse.json({
            success: true,
            message: 'Account deleted successfully',
        })
    } catch (error: unknown) {
        console.error('API DELETE /api/v1/accounts/[id] error:', error)
        const message = error instanceof Error ? error.message : 'Failed to delete account'
        return NextResponse.json(
            { success: false, error: message },
            { status: 400 }
        )
    }
})
