import dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });
import { neon } from '@neondatabase/serverless';

const sql = neon(process.env.DATABASE_URL!.replace(/\.neon\.tech\./, '.neon.tech'));

async function main() {
    const mappings = await sql`SELECT * FROM auth_identity_mappings;`;
    console.log('Current mappings in auth_identity_mappings:', mappings);
}
main();
