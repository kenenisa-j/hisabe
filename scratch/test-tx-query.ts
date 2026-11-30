import dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });
import { neon } from '@neondatabase/serverless';

const sql = neon(process.env.DATABASE_URL!.replace(/\.neon\.tech\./, '.neon.tech'));

async function testQuery() {
    const userId = 'user_3KDwXu2HwLlqGu8oa46K7GsfGqu';
    const limit = 5;
    const offset = 0;
    const filter = { type: undefined, accountId: undefined, categoryId: undefined, startDate: undefined, endDate: undefined };

    try {
        const rows = await sql`
            SELECT 
              t.id,
              t.user_id,
              t.account_id,
              t.category_id,
              t.type,
              t.amount,
              t.currency,
              t.base_amount_etb,
              t.description,
              t.transaction_date,
              t.created_at,
              a.name AS account_name,
              c.name AS category_name,
              c.icon AS category_icon
            FROM transactions t
            LEFT JOIN accounts a ON t.account_id = a.id
            LEFT JOIN categories c ON t.category_id = c.id
            WHERE t.user_id = ${userId}
              AND (${filter.type || null}::text IS NULL OR t.type = ${filter.type || null})
              AND (${filter.accountId || null}::uuid IS NULL OR t.account_id = ${filter.accountId || null}::uuid)
              AND (${filter.categoryId || null}::uuid IS NULL OR t.category_id = ${filter.categoryId || null}::uuid)
              AND (${filter.startDate || null}::text IS NULL OR t.transaction_date >= ${filter.startDate || null}::date)
              AND (${filter.endDate || null}::text IS NULL OR t.transaction_date <= ${filter.endDate || null}::date)
            ORDER BY t.transaction_date DESC, t.created_at DESC
            LIMIT ${limit} OFFSET ${offset}
        `;
        console.log('Query SUCCESS! Rows:', JSON.stringify(rows, null, 2));
    } catch (e) {
        console.error('Query FAILED:', e);
    }
}
testQuery();
