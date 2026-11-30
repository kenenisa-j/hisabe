import dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });
import { neon } from '@neondatabase/serverless';

const sql = neon(process.env.DATABASE_URL!.replace(/\.neon\.tech\./, '.neon.tech'));

async function run() {
    const profiles = await sql`
        SELECT 
            p.id, 
            p.email, 
            p.full_name, 
            m.firebase_uid,
            (SELECT COUNT(*) FROM accounts a WHERE a.user_id = p.id) as accounts,
            (SELECT COUNT(*) FROM transactions t WHERE t.user_id = p.id) as txs,
            (SELECT COUNT(*) FROM budgets b WHERE b.user_id = p.id) as budgets,
            (SELECT COUNT(*) FROM savings_goals s WHERE s.user_id = p.id) as goals
        FROM profiles p
        LEFT JOIN auth_identity_mappings m ON m.canonical_user_id = p.id
        ORDER BY txs DESC, accounts DESC;
    `;
    console.log(JSON.stringify(profiles, null, 2));
}
run();
