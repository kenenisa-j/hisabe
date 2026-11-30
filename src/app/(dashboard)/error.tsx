'use client'

import { useEffect } from 'react'
import { useRouter } from 'next/navigation'

export default function DashboardError({
  error,
  reset,
}: {
  error: Error & { digest?: string }
  reset: () => void
}) {
  const router = useRouter()

  useEffect(() => {
    const msg = error?.message?.toLowerCase() ?? ''
    if (
      msg.includes('unauthorized') ||
      msg.includes('unauthenticated') ||
      msg.includes('not logged in') ||
      msg.includes('no session') ||
      msg.includes('firebase') ||
      error?.digest?.includes('NEXT_REDIRECT')
    ) {
      router.replace('/sign-in')
    }
  }, [error, router])

  return (
    <div className="min-h-screen flex items-center justify-center bg-gray-50">
      <div className="text-center p-8 max-w-md">
        <div className="text-6xl mb-4">⚠️</div>
        <h2 className="text-xl font-bold text-gray-800 mb-2">Something went wrong</h2>
        <p className="text-gray-500 mb-6 text-sm">
          {error?.message || 'An unexpected error occurred.'}
        </p>
        <div className="flex gap-3 justify-center">
          <button
            onClick={reset}
            className="px-4 py-2 bg-green-700 text-white rounded-lg text-sm font-medium hover:bg-green-800"
          >
            Try Again
          </button>
          <button
            onClick={() => router.replace('/sign-in')}
            className="px-4 py-2 border border-gray-300 text-gray-700 rounded-lg text-sm font-medium hover:bg-gray-50"
          >
            Sign In
          </button>
        </div>
      </div>
    </div>
  )
}
