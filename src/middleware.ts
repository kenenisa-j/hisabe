import { NextRequest, NextResponse } from 'next/server'

/**
 * Middleware: Redirect unauthenticated users away from protected dashboard routes.
 * We cannot verify Firebase tokens here (Edge Runtime has no Firebase Admin),
 * so we check for the presence of the Firebase auth session cookie.
 * The actual token verification happens inside each server action / API route.
 */

const PROTECTED_PREFIXES = [
  '/dashboard',
  '/accounts',
  '/transactions',
  '/budgets',
  '/goals',
  '/reports',
  '/debts',
  '/settings',
  '/notifications',
]

const PUBLIC_PATHS = [
  '/sign-in',
  '/sign-up',
  '/forgot-password',
  '/how-it-works',
  '/',
  '/api',
  '/_next',
  '/logos',
  '/icons',
  '/favicon',
]

export function middleware(request: NextRequest) {
  const { pathname } = request.nextUrl

  // Allow public paths through
  if (PUBLIC_PATHS.some((p) => pathname.startsWith(p))) {
    return NextResponse.next()
  }

  // Check if the path is a protected dashboard route
  const isProtected = PROTECTED_PREFIXES.some((p) => pathname.startsWith(p))
  if (!isProtected) {
    return NextResponse.next()
  }

  // Look for Firebase auth indicators in cookies
  // Firebase sets __session or firebaseToken cookies depending on configuration
  const sessionCookie = request.cookies.get('__session')?.value
  const firebaseCookie =
    request.cookies.get('firebaseToken')?.value ||
    request.cookies.get('firebase-auth-token')?.value ||
    // Check for any firebase auth cookie pattern
    [...request.cookies.getAll()].find((c) => c.name.startsWith('firebase:authUser'))?.value

  if (!sessionCookie && !firebaseCookie) {
    // No auth cookie present — redirect to sign-in
    const signInUrl = new URL('/sign-in', request.url)
    signInUrl.searchParams.set('redirect', pathname)
    return NextResponse.redirect(signInUrl)
  }

  return NextResponse.next()
}

export const config = {
  matcher: [
    /*
     * Match all request paths except for the ones starting with:
     * - _next/static (static files)
     * - _next/image (image optimization files)
     * - favicon.ico (favicon file)
     * - public folder files
     */
    '/((?!_next/static|_next/image|favicon.ico|logos|icons|.*\\.(?:svg|png|jpg|jpeg|gif|webp)$).*)',
  ],
}
