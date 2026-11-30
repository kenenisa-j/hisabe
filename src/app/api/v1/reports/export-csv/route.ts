import { NextRequest, NextResponse } from 'next/server'
import { withApiAuth, AuthenticatedContext } from '@/lib/api-auth'
import { sql } from '@/lib/db'
import { convertToCSV } from '@/lib/csv-exporter'

export const GET = withApiAuth(async (req: NextRequest, { userId }: AuthenticatedContext) => {
    try {
        const rows = await sql`
            SELECT
              t.id,
              t.transaction_date,
              t.type,
              t.amount,
              a.name AS account_name,
              COALESCE(c.name, 'Uncategorized') AS category_name,
              COALESCE(t.description, '') AS description,
              t.created_at
            FROM transactions t
            LEFT JOIN accounts a ON t.account_id = a.id
            LEFT JOIN categories c ON t.category_id = c.id
            WHERE t.user_id = ${userId}
            ORDER BY t.transaction_date DESC
        `

        const headers = [
            { key: 'transaction_date', label: 'Date' },
            { key: 'type', label: 'Type' },
            { key: 'amount', label: 'Amount (ETB)' },
            { key: 'account_name', label: 'Account' },
            { key: 'category_name', label: 'Category' },
            { key: 'description', label: 'Description' },
        ]

        const csvContent = convertToCSV(rows, headers)
        const filename = `Hisabe_Transactions_${new Date().toISOString().split('T')[0]}.csv`

        return new NextResponse(csvContent, {
            status: 200,
            headers: {
                'Content-Type': 'text/csv; charset=utf-8',
                'Content-Disposition': `attachment; filename="${filename}"`,
            },
        })
    } catch (error: unknown) {
        console.error('API GET /api/v1/reports/export-csv error:', error)
        const message = error instanceof Error ? error.message : 'Failed to export CSV'
        return NextResponse.json({ success: false, error: message }, { status: 500 })
    }
})
