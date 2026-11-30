import dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });
import { neon } from '@neondatabase/serverless';

const sql = neon(process.env.DATABASE_URL!.replace(/\.neon\.tech\./, '.neon.tech'));

async function run() {
    const userId = 'user_3KDwXu2HwLlqGu8oa46K7GsfGqu';
    const accounts = await sql`SELECT id, name, balance FROM accounts WHERE user_id = ${userId}`;
    console.log('Accounts:');
    accounts.forEach(a => console.log(`  ${a.name} (${a.id}): balance = ${a.balance}`));

    const txs = await sql`SELECT id, amount, type, description, account_id, created_at FROM transactions WHERE user_id = ${userId} ORDER BY created_at DESC LIMIT 10`;
    console.log('Recent 10 Transactions:');
    txs.forEach(t => console.log(`  id: ${t.id}, amount: ${t.amount}, type: ${t.type}, desc: ${t.description}, acc: ${t.account_id}, created: ${t.created_at}`));
}

run();
