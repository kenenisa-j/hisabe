import dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });
import { initializeApp, cert } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { authenticateServerRequest } from '../src/lib/firebase/server-auth';
import { sql } from '../src/lib/db';

function normalizePrivateKey(rawKey: string): string {
    let key = rawKey.trim();
    if ((key.startsWith('"') && key.endsWith('"')) || (key.startsWith("'") && key.endsWith("'"))) {
        key = key.slice(1, -1);
    }
    return key.replace(/\\n/g, '\n').replace(/\r/g, '');
}

async function testAuth() {
    const saKey = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_KEY!);
    if (saKey.private_key) saKey.private_key = normalizePrivateKey(saKey.private_key);
    
    // Mint token for user A6Lp1cMbE6TmfyrXuLkPHf5wcRe2 (kenenisajaleto7@gmail.com)
    const uid = 'A6Lp1cMbE6TmfyrXuLkPHf5wcRe2';
    const app = initializeApp({
        credential: cert(saKey),
        projectId: process.env.FIREBASE_PROJECT_ID,
    }, 'test-auth-app');
    const auth = getAuth(app);
    const customToken = await auth.createCustomToken(uid);

    const apiKey = process.env.NEXT_PUBLIC_FIREBASE_API_KEY!;
    const res = await fetch(`https://identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key=${apiKey}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ token: customToken, returnSecureToken: true }),
    });
    const data = await res.json();
    const idToken = data.idToken;

    console.log('Got ID token for UID:', uid);

    // Call authenticateServerRequest
    const result = await authenticateServerRequest(`Bearer ${idToken}`);
    console.log('\n--- AUTHENTICATION & IDENTITY RESOLUTION RESULT ---');
    console.log('Firebase UID:     ', result.firebaseUid);
    console.log('Canonical User ID:', result.canonicalUserId);
    console.log('Is Mapped:        ', result.isMapped);
    console.log('Email:            ', result.email);

    // Query accounts for resolved canonical user ID
    const accounts = await sql`SELECT id, name, type, balance FROM accounts WHERE user_id = ${result.canonicalUserId};`;
    console.log(`\nFound ${accounts.length} accounts for canonical user:`, accounts);

    // Query transactions for resolved canonical user ID
    const txs = await sql`SELECT id, description, amount, type, transaction_date FROM transactions WHERE user_id = ${result.canonicalUserId};`;
    console.log(`\nFound ${txs.length} transactions for canonical user:`, txs);
}

testAuth().catch(console.error);
