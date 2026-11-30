import dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });
import { neon } from '@neondatabase/serverless';

const sql = neon(process.env.DATABASE_URL!.replace(/\.neon\.tech\./, '.neon.tech'));

async function main() {
    const cols = await sql`
        SELECT column_name, data_type 
        FROM information_schema.columns 
        WHERE table_name = 'transactions'
        ORDER BY ordinal_position;
    `;
    console.log('transactions columns:', cols.map(c => `${c.column_name}: ${c.data_type}`));
}
main();
