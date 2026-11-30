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

const saKey = process.env.FIREBASE_SERVICE_ACCOUNT_KEY;
if (saKey) {
    const parsed = JSON.parse(saKey);
    if (parsed.private_key) parsed.private_key = normalizePrivateKey(parsed.private_key);
    const app = initializeApp({
        credential: cert(parsed),
        projectId: process.env.FIREBASE_PROJECT_ID || parsed.project_id,
    });
    const auth = getAuth(app);
    auth.listUsers().then((res) => {
        console.log('Firebase Users Count:', res.users.length);
        res.users.forEach((u) => {
            console.log(`UID: ${u.uid} | Email: ${u.email} | Providers: ${u.providerData.map(p => p.providerId).join(', ')}`);
        });
        process.exit(0);
    }).catch(err => {
        console.error(err);
        process.exit(1);
    });
} else {
    console.error('No FIREBASE_SERVICE_ACCOUNT_KEY');
    process.exit(1);
}
