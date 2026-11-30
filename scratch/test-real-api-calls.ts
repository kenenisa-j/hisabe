import dotenv from 'dotenv';
dotenv.config({ path: '.env.local' });
import { initializeApp, cert } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

function normalizePrivateKey(rawKey: string): string {
    let key = rawKey.trim();
    if ((key.startsWith('"') && key.endsWith('"')) || (key.startsWith("'") && key.endsWith("'"))) {
        key = key.slice(1, -1);
    }
    return key.replace(/\\n/g, '\n').replace(/\r/g, '');
}

async function run() {
    const saKey = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_KEY!);
    if (saKey.private_key) saKey.private_key = normalizePrivateKey(saKey.private_key);
    const app = initializeApp({
        credential: cert(saKey),
        projectId: process.env.FIREBASE_PROJECT_ID,
    });
    const auth = getAuth(app);

    // Test with user A6Lp1cMbE6TmfyrXuLkPHf5wcRe2 (kenenisajaleto7@gmail.com)
    const uid = 'A6Lp1cMbE6TmfyrXuLkPHf5wcRe2';
    const customToken = await auth.createCustomToken(uid);

    const apiKey = process.env.NEXT_PUBLIC_FIREBASE_API_KEY!;
    const res = await fetch(`https://identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key=${apiKey}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ token: customToken, returnSecureToken: true }),
    });
    const data = await res.json();
    const idToken = data.idToken;

    if (!idToken) {
        console.error('Failed to get idToken:', data);
        process.exit(1);
    }

    console.log('✓ Successfully minted real Firebase ID token for UID:', uid);

    const endpoints = [
        '/api/v1/accounts',
        '/api/v1/transactions?limit=5',
        '/api/v1/budgets',
        '/api/v1/savings-goals',
        '/api/v1/reports?period=this_month',
    ];

    for (const ep of endpoints) {
        const start = Date.now();
        const apiRes = await fetch(`http://localhost:3000${ep}`, {
            headers: {
                'Authorization': `Bearer ${idToken}`,
                'Accept': 'application/json',
            },
        });
        const elapsed = Date.now() - start;
        const body = await apiRes.json();
        console.log(`\nEndpoint: ${ep}`);
        console.log(`Status:   ${apiRes.status} (${elapsed}ms)`);
        console.log(`Response:`, JSON.stringify(body).slice(0, 300));
    }
}

run().catch(console.error);
