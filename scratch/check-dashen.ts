import dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });
import { neon } from '@neondatabase/serverless';

const sql = neon(process.env.DATABASE_URL!.replace(/\.neon\.tech\./, '.neon.tech'));

async function run() {
    const dashenId = '635a8f7d-bfb3-434b-80ca-14900e75f49f';
    const [acc] = await sql`SELECT id, name, balance FROM accounts WHERE id = ${dashenId}`;
    console.log('Dashen Bank Account:', acc);

    const txs = await sql`SELECT id, amount, type, description, created_at FROM transactions WHERE account_id = ${dashenId} ORDER BY created_at DESC`;
    console.log('Dashen Bank Transactions count:', txs.length);
    console.log(txs);
}

run();
