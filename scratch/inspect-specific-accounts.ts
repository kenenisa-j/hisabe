import dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });
import { neon } from '@neondatabase/serverless';

const sql = neon(process.env.DATABASE_URL!.replace(/\.neon\.tech\./, '.neon.tech'));

async function inspect() {
    const ids = ['user_3JuyEhBXpXeKmnWhYwMECLdZAwK', 'A6Lp1cMbE6TmfyrXuLkPHf5wcRe2', 'user_3KDwXu2HwLlqGu8oa46K7GsfGqu', 'cCoZL09H5bPGCtiLlSFfEcUAVQ72'];
    for (const id of ids) {
        console.log(`\n=== PROFILE: ${id} ===`);
        const accs = await sql`SELECT id, name, type, balance FROM accounts WHERE user_id = ${id}`;
        console.log('Accounts:', accs);
        const txs = await sql`SELECT id, description, amount, type, transaction_date FROM transactions WHERE user_id = ${id} LIMIT 5`;
        console.log('Transactions (first 5):', txs);
    }
}
inspect();
