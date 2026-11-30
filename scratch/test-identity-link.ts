import dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });
import { neon } from '@neondatabase/serverless';

const sql = neon(process.env.DATABASE_URL!.replace(/\.neon\.tech\./, '.neon.tech'));

async function testLink() {
    const email = 'kenenisajaleto7@gmail.com';
    const firebaseUid = 'A6Lp1cMbE6TmfyrXuLkPHf5wcRe2';

    // 1. Check existing profiles
    const existing = await sql`
        SELECT id, email, full_name FROM profiles
        WHERE LOWER(email) = ${email.toLowerCase()}
        ORDER BY (CASE WHEN id LIKE 'user_%' THEN 0 ELSE 1 END), created_at ASC;
    `;
    console.log('Profiles matching email:', existing);

    // 2. Check current mappings
    const mappings = await sql`
        SELECT * FROM auth_identity_mappings 
        WHERE firebase_uid = ${firebaseUid} OR canonical_user_id IN (${existing.map(p => p.id)});
    `;
    console.log('Existing mappings:', mappings);
}

testLink();
