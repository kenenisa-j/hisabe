import type { Metadata, Viewport } from 'next'
import { Inter } from 'next/font/google'
import { AuthProvider } from '@/providers/auth-provider'
import { PWAInstallPrompt } from '@/components/mobile/pwa-install-prompt'
import './globals.css'

const inter = Inter({ subsets: ['latin'] })

export const viewport: Viewport = {
  themeColor: '#020617',
  width: 'device-width',
  initialScale: 1,
  maximumScale: 1,
  userScalable: false,
}

export const metadata: Metadata = {
  title: 'Hisabe ሒሳብ — Ethiopian Finance',
  description: 'Track your ETB & USD expenses, budgets, savings, and debts — built for Ethiopia.',
  manifest: '/manifest.webmanifest',
  icons: [
    { rel: 'icon', url: '/icon.svg', type: 'image/svg+xml' },
    { rel: 'icon', url: '/hisabe-logo.png', type: 'image/png' },
    { rel: 'apple-touch-icon', url: '/hisabe-logo.png' }
  ],
  appleWebApp: {
    capable: true,
    statusBarStyle: 'black-translucent',
    title: 'Hisabe ሒሳብ',
  },
  formatDetection: {
    telephone: false,
  },
}

export default function RootLayout({
  children,
}: {
  children: React.ReactNode
}) {
  return (
    <html lang="en" className="theme-light" suppressHydrationWarning>
      <head>
        <script
          dangerouslySetInnerHTML={{
            __html: `
              (function() {
                try {
                  var saved = localStorage.getItem('hisabe_theme') || 'light';
                  var root = document.documentElement;
                  root.classList.remove('dark', 'theme-dark', 'theme-light');
                  if (saved === 'dark') {
                    root.classList.add('dark', 'theme-dark');
                  } else if (saved === 'system') {
                    if (window.matchMedia('(prefers-color-scheme: dark)').matches) {
                      root.classList.add('dark', 'theme-dark');
                    } else {
                      root.classList.add('theme-light');
                    }
                  } else {
                    root.classList.add('theme-light');
                  }
                } catch(e) {}
              })();
            `,
          }}
        />
      </head>
      <body className={inter.className} suppressHydrationWarning>
        <AuthProvider>
          {children}
          <PWAInstallPrompt />
        </AuthProvider>
      </body>
    </html>
  )
}