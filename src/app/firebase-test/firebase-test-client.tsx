'use client'

import { useState } from 'react'
import {
    createUserWithEmailAndPassword,
    signInWithEmailAndPassword,
    signOut,
    onAuthStateChanged,
    User,
} from 'firebase/auth'
import { useEffect } from 'react'
import { firebaseAuth, isFirebaseClientConfigured } from '@/lib/firebase/client'

/**
 * Client component for testing Firebase Email/Password authentication.
 *
 * This component is ONLY used by the dev-only /firebase-test page.
 * It interacts exclusively with Firebase Auth — no Hisabe database,
 * no profiles, no financial data, no account linking, no custom claims.
 */
export function FirebaseTestClient() {
    const isConfigured = isFirebaseClientConfigured()
    const [email, setEmail] = useState('')
    const [password, setPassword] = useState('')
    const [firebaseUser, setFirebaseUser] = useState<User | null>(null)
    const [loading, setLoading] = useState(false)
    const [authInitialized, setAuthInitialized] = useState(false)
    const [result, setResult] = useState<{
        type: 'success' | 'error'
        message: string
    } | null>(null)

    useEffect(() => {
        if (!isConfigured) return
        try {
            const unsubscribe = onAuthStateChanged(firebaseAuth, (user) => {
                setFirebaseUser(user)
                setAuthInitialized(true)
            })
            return () => unsubscribe()
        } catch (err: unknown) {
            const message = err instanceof Error ? err.message : 'Failed to initialize Firebase Auth.'
            // Schedule outside the synchronous effect body to avoid cascading renders
            setTimeout(() => setResult({ type: 'error', message }), 0)
        }
    }, [isConfigured])

    if (!isConfigured) {
        return (
            <div className="rounded-xl border border-rose-500/30 bg-slate-900 p-6 shadow-xl text-left">
                <div className="flex items-center space-x-2 text-rose-400 font-bold mb-2">
                    <span>⚠️</span>
                    <span>Firebase Credentials Missing</span>
                </div>
                <p className="text-xs text-slate-300 mb-4 leading-relaxed">
                    Firebase web credentials are not configured in your <code className="bg-slate-800 px-1 py-0.5 rounded text-amber-300 font-mono">.env.local</code> file.
                </p>
                <div className="rounded-lg border border-slate-800 bg-slate-950/70 p-3 mb-4 text-xs font-mono text-slate-400 overflow-x-auto space-y-1">
                    <p className="text-slate-500"># Add these to .env.local:</p>
                    <p>NEXT_PUBLIC_FIREBASE_API_KEY=AIzaSy...</p>
                    <p>NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN=your-app.firebaseapp.com</p>
                    <p>NEXT_PUBLIC_FIREBASE_PROJECT_ID=your-app-id</p>
                    <p>NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET=your-app.appspot.com</p>
                    <p>NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID=123456789</p>
                    <p>NEXT_PUBLIC_FIREBASE_APP_ID=1:123456:web:abc</p>
                </div>
                <p className="text-[11px] text-slate-500">
                    After adding these to <code className="text-slate-400 font-mono">.env.local</code>, restart the dev server (<code className="text-slate-400 font-mono">npm run dev</code>) and reload this page.
                </p>
            </div>
        )
    }

    const clearResult = () => setResult(null)

    const handleSignUp = async () => {
        clearResult()
        if (!email || !password) {
            setResult({ type: 'error', message: 'Email and password are required.' })
            return
        }
        if (password.length < 6) {
            setResult({ type: 'error', message: 'Password must be at least 6 characters.' })
            return
        }
        setLoading(true)
        try {
            const credential = await createUserWithEmailAndPassword(
                firebaseAuth,
                email,
                password
            )
            setResult({
                type: 'success',
                message: `Account created. Firebase UID: ${credential.user.uid}`,
            })
        } catch (err: unknown) {
            const message =
                err instanceof Error ? err.message : 'Sign-up failed.'
            setResult({ type: 'error', message })
        } finally {
            setLoading(false)
        }
    }

    const handleSignIn = async () => {
        clearResult()
        if (!email || !password) {
            setResult({ type: 'error', message: 'Email and password are required.' })
            return
        }
        setLoading(true)
        try {
            const credential = await signInWithEmailAndPassword(
                firebaseAuth,
                email,
                password
            )
            setResult({
                type: 'success',
                message: `Signed in. Firebase UID: ${credential.user.uid}`,
            })
        } catch (err: unknown) {
            const message =
                err instanceof Error ? err.message : 'Sign-in failed.'
            setResult({ type: 'error', message })
        } finally {
            setLoading(false)
        }
    }

    const handleSignOut = async () => {
        clearResult()
        setLoading(true)
        try {
            await signOut(firebaseAuth)
            setResult({ type: 'success', message: 'Signed out of Firebase.' })
        } catch (err: unknown) {
            const message =
                err instanceof Error ? err.message : 'Sign-out failed.'
            setResult({ type: 'error', message })
        } finally {
            setLoading(false)
        }
    }

    return (
        <div className="rounded-xl border border-slate-800 bg-slate-900 p-6 shadow-xl">
            <h2 className="text-lg font-bold text-white mb-1">
                Firebase Auth Test
            </h2>
            <p className="text-xs text-slate-400 mb-5">
                Email/Password — isolated from Hisabe data
            </p>

            {/* Current Firebase Auth State */}
            <div className="mb-5 rounded-lg border border-slate-700 bg-slate-800/50 p-3">
                <p className="text-xs font-medium text-slate-400 mb-1">
                    Firebase Auth State
                </p>
                {!authInitialized ? (
                    <p className="text-sm text-slate-500">Initializing…</p>
                ) : firebaseUser ? (
                    <div className="space-y-1">
                        <p className="text-sm text-emerald-400">✓ Signed In</p>
                        <p className="text-xs text-slate-300 font-mono break-all">
                            UID: {firebaseUser.uid}
                        </p>
                        <p className="text-xs text-slate-300">
                            Email: {firebaseUser.email}
                        </p>
                        <p className="text-xs text-slate-300">
                            Verified: {firebaseUser.emailVerified ? 'Yes' : 'No'}
                        </p>
                    </div>
                ) : (
                    <p className="text-sm text-slate-500">Not signed in</p>
                )}
            </div>

            {/* Result Message */}
            {result && (
                <div
                    className={`mb-4 rounded-lg border p-3 text-sm ${
                        result.type === 'success'
                            ? 'border-emerald-500/30 bg-emerald-500/10 text-emerald-300'
                            : 'border-rose-500/30 bg-rose-500/10 text-rose-300'
                    }`}
                >
                    {result.message}
                </div>
            )}

            {/* Form */}
            {!firebaseUser && (
                <div className="space-y-3 mb-4">
                    <div>
                        <label
                            htmlFor="fb-test-email"
                            className="block text-xs font-medium text-slate-400 mb-1"
                        >
                            Test Email
                        </label>
                        <input
                            id="fb-test-email"
                            type="email"
                            value={email}
                            onChange={(e) => setEmail(e.target.value)}
                            placeholder="test@example.com"
                            className="w-full rounded-md border border-slate-700 bg-slate-800 px-3 py-2 text-sm text-white placeholder:text-slate-500 outline-none focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
                            disabled={loading}
                        />
                    </div>
                    <div>
                        <label
                            htmlFor="fb-test-password"
                            className="block text-xs font-medium text-slate-400 mb-1"
                        >
                            Password
                        </label>
                        <input
                            id="fb-test-password"
                            type="password"
                            value={password}
                            onChange={(e) => setPassword(e.target.value)}
                            placeholder="Min 6 characters"
                            className="w-full rounded-md border border-slate-700 bg-slate-800 px-3 py-2 text-sm text-white placeholder:text-slate-500 outline-none focus:border-blue-500 focus:ring-1 focus:ring-blue-500"
                            disabled={loading}
                        />
                    </div>
                </div>
            )}

            {/* Actions */}
            <div className="flex gap-2">
                {!firebaseUser ? (
                    <>
                        <button
                            type="button"
                            onClick={handleSignUp}
                            disabled={loading}
                            className="flex-1 rounded-md bg-blue-600 px-4 py-2 text-sm font-medium text-white hover:bg-blue-500 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
                        >
                            {loading ? 'Working…' : 'Sign Up'}
                        </button>
                        <button
                            type="button"
                            onClick={handleSignIn}
                            disabled={loading}
                            className="flex-1 rounded-md bg-slate-700 px-4 py-2 text-sm font-medium text-white hover:bg-slate-600 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
                        >
                            {loading ? 'Working…' : 'Sign In'}
                        </button>
                    </>
                ) : (
                    <button
                        type="button"
                        onClick={handleSignOut}
                        disabled={loading}
                        className="w-full rounded-md bg-rose-600 px-4 py-2 text-sm font-medium text-white hover:bg-rose-500 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
                    >
                        {loading ? 'Working…' : 'Sign Out of Firebase'}
                    </button>
                )}
            </div>

            <p className="mt-4 text-[10px] text-slate-600 text-center">
                This form interacts with Firebase Auth only. No Hisabe database operations.
            </p>
        </div>
    )
}
