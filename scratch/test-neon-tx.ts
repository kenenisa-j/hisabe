import dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });
import { neon } from '@neondatabase/serverless';
import { sql, sqlRaw } from '../src/lib/db';

async function test() {
    try {
        console.log('Testing sql.transaction with array of sqlRaw...');
        const testAccId = '635a8f7d-bfb3-434b-80ca-14900e75f49f';
        const [accBefore] = await sql`SELECT balance FROM accounts WHERE id = ${testAccId}`;
        console.log('Balance before:', accBefore.balance);

        const delta = 10;
        await sql.transaction([
            sqlRaw`UPDATE accounts SET balance = balance + ${delta} WHERE id = ${testAccId}`,
            sqlRaw`UPDATE accounts SET balance = balance - ${delta} WHERE id = ${testAccId}`
        ]);
        console.log('Transaction succeeded!');
    } catch (e) {
        console.error('Transaction error:', e);
    }
}
test();
