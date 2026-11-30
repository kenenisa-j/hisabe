import { notFound } from 'next/navigation'
import { FirebaseTestClient } from './firebase-test-client'

/**
 * Development-only Firebase Authentication test page.
 *
 * This page is restricted to development environments only.
 * In production builds (NODE_ENV === 'production'), it returns a 404.
 *
 * Purpose: Verify Firebase Email/Password sign-up and sign-in work
 * with the configured Firebase project before integrating into the
 * main Hisabe authentication flow.
 *
 * Safety guarantees:
 * - Does NOT create, update, or delete any Hisabe profiles, accounts,
 *   transactions, or database records.
 * - Does NOT implement account linking, custom claims, or legacy mapping.
 * - Does NOT modify Clerk authentication or any existing auth flows.
 * - Uses Firebase Client SDK only (no Admin SDK, no server mutations).
 *
 * Note: This route is behind Clerk middleware, so you must be signed
 * into Clerk in the browser before navigating here during development.
 */
export default function FirebaseTestPage() {
    if (process.env.NODE_ENV === 'production') {
        notFound()
    }

    return (
        <div className="min-h-screen bg-slate-950 flex items-center justify-center p-4">
            <div className="w-full max-w-md">
                <div className="mb-6 rounded-lg border border-amber-500/30 bg-amber-500/10 p-4">
                    <p className="text-sm font-semibold text-amber-400">
                        ⚠ Development-Only Test Page
                    </p>
                    <p className="mt-1 text-xs text-amber-300/70">
                        This page tests Firebase Authentication in isolation.
                        It does not affect Hisabe user data, profiles, or financial records.
                        This page is not accessible in production.
                    </p>
                </div>
                <FirebaseTestClient />
            </div>
        </div>
    )
}
