'use client'

import { useEffect } from 'react'
import Link from 'next/link'
import { useRouter } from 'next/navigation'
import { useAuth } from '@/providers/auth-provider'
import { HisabeLogoMark } from '@/components/layout/HisabeLogo'
import {
    ArrowRight,
    TrendingUp,
    Wallet,
    PieChart,
    Target,
    CreditCard,
    BarChart3,
    Shield,
    Smartphone,
    ChevronRight,
} from 'lucide-react'

const features = [
    {
        icon: Wallet,
        title: 'Multi-Currency Accounts',
        desc: 'Track ETB & USD accounts — cash, bank, mobile money all in one place.',
    },
    {
        icon: PieChart,
        title: 'Smart Budgets',
        desc: 'Set monthly budgets per category and get real-time alerts before you overspend.',
    },
    {
        icon: TrendingUp,
        title: 'Expense Tracking',
        desc: 'Log every transaction in seconds. Categorize, tag, and search with ease.',
    },
    {
        icon: Target,
        title: 'Savings Goals',
        desc: 'Define targets, automate contributions, and watch your progress grow.',
    },
    {
        icon: CreditCard,
        title: 'Debt Management',
        desc: "Track what you owe and what's owed to you. Never forget a payment.",
    },
    {
        icon: BarChart3,
        title: 'Financial Reports',
        desc: 'Beautiful charts and insights to understand your spending patterns.',
    },
]

const stats = [
    { value: 'ETB & USD', label: 'Multi-currency support' },
    { value: '100%', label: 'Free to use' },
    { value: 'PWA', label: 'Works offline & as app' },
    { value: 'Secure', label: 'Powered by Firebase' },
]

export default function LandingPage() {
    const { user, loading } = useAuth()
    const router = useRouter()

    useEffect(() => {
        if (!loading && user) {
            router.replace('/dashboard')
        }
    }, [user, loading, router])

    if (loading || user) return null

    return (
        <div className="min-h-screen bg-slate-950 text-white overflow-x-hidden">
            {/* ── NAV ── */}
            <header className="fixed top-0 inset-x-0 z-50 border-b border-slate-800/60 bg-slate-950/80 backdrop-blur-xl">
                <div className="mx-auto flex h-16 max-w-7xl items-center justify-between px-4 sm:px-6">
                    <div className="flex items-center gap-3">
                        <HisabeLogoMark size={36} />
                        <span className="text-base font-bold tracking-tight">
                            Hisabe <span className="text-amber-400">ሒሳብ</span>
                        </span>
                    </div>
                    <div className="flex items-center gap-3">
                        <Link
                            href="/sign-in"
                            className="rounded-lg px-4 py-2 text-sm font-medium text-slate-300 transition-colors hover:text-white"
                        >
                            Sign in
                        </Link>
                        <Link
                            href="/sign-up"
                            className="flex items-center gap-1.5 rounded-lg bg-amber-500 px-4 py-2 text-sm font-semibold text-slate-950 transition-all hover:bg-amber-400 shadow-lg shadow-amber-500/20"
                        >
                            Get Started
                            <ChevronRight className="h-4 w-4" />
                        </Link>
                    </div>
                </div>
            </header>

            {/* ── HERO ── */}
            <section className="relative flex min-h-screen flex-col items-center justify-center px-4 pt-16 text-center">
                {/* Ambient glow */}
                <div className="pointer-events-none absolute inset-0 overflow-hidden">
                    <div className="absolute left-1/2 top-1/3 h-[600px] w-[700px] -translate-x-1/2 -translate-y-1/2 rounded-full bg-amber-500/[0.08] blur-3xl" />
                    <div className="absolute left-1/4 bottom-1/4 h-[400px] w-[400px] rounded-full bg-emerald-500/[0.06] blur-3xl" />
                    <div className="absolute right-1/4 top-1/4 h-[300px] w-[300px] rounded-full bg-amber-600/[0.05] blur-3xl" />
                </div>

                {/* Badge */}
                <div className="mb-8 inline-flex items-center gap-2 rounded-full border border-amber-500/30 bg-amber-500/10 px-4 py-1.5 text-xs font-semibold text-amber-300 backdrop-blur">
                    <span className="relative flex h-2 w-2">
                        <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-amber-400 opacity-75" />
                        <span className="relative inline-flex h-2 w-2 rounded-full bg-amber-500" />
                    </span>
                    Built for Ethiopia — ለኢትዮጵያ
                </div>

                <h1 className="relative mx-auto max-w-4xl text-5xl font-extrabold leading-tight tracking-tight sm:text-6xl md:text-7xl">
                    Your Money.{' '}
                    <span className="bg-gradient-to-r from-amber-300 via-amber-400 to-amber-500 bg-clip-text text-transparent">
                        Your Control.
                    </span>
                </h1>

                <p className="relative mt-6 max-w-2xl text-lg text-slate-400 leading-relaxed sm:text-xl">
                    Hisabe is the personal finance OS built for Ethiopians. Track ETB & USD accounts,
                    budgets, goals, and debts — all in one beautiful app.
                </p>

                <div className="relative mt-10 flex flex-col items-center gap-4 sm:flex-row sm:justify-center">
                    <Link
                        href="/sign-up"
                        className="group flex items-center gap-2 rounded-xl bg-gradient-to-r from-amber-500 to-amber-600 px-8 py-4 text-base font-bold text-slate-950 shadow-xl shadow-amber-500/25 transition-all hover:from-amber-400 hover:to-amber-500 hover:shadow-amber-400/30 hover:-translate-y-0.5"
                    >
                        Get Started — It&apos;s Free
                        <ArrowRight className="h-5 w-5 transition-transform group-hover:translate-x-1" />
                    </Link>
                    <Link
                        href="/sign-in"
                        className="flex items-center gap-2 rounded-xl border border-slate-700 bg-slate-900/80 px-8 py-4 text-base font-semibold text-slate-200 backdrop-blur transition-all hover:border-slate-600 hover:bg-slate-800 hover:-translate-y-0.5"
                    >
                        I already have an account
                    </Link>
                </div>

                {/* Stats strip */}
                <div className="relative mt-20 grid grid-cols-2 gap-px overflow-hidden rounded-2xl border border-slate-800/60 bg-slate-800/40 sm:grid-cols-4 backdrop-blur-sm">
                    {stats.map((s) => (
                        <div
                            key={s.label}
                            className="flex flex-col items-center gap-1 bg-slate-900/60 px-6 py-5"
                        >
                            <span className="text-xl font-extrabold text-amber-400">{s.value}</span>
                            <span className="text-xs text-slate-400">{s.label}</span>
                        </div>
                    ))}
                </div>
            </section>

            {/* ── FEATURES ── */}
            <section className="relative py-24 px-4">
                <div className="mx-auto max-w-7xl">
                    <div className="mb-16 text-center">
                        <p className="mb-3 text-sm font-semibold uppercase tracking-widest text-amber-400">
                            Everything you need
                        </p>
                        <h2 className="text-3xl font-bold tracking-tight sm:text-4xl">
                            All your finances, one place
                        </h2>
                        <p className="mt-4 text-slate-400 max-w-xl mx-auto">
                            From daily transactions to long-term savings goals — Hisabe covers every corner of your financial life.
                        </p>
                    </div>

                    <div className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
                        {features.map(({ icon: Icon, title, desc }) => (
                            <div
                                key={title}
                                className="group relative overflow-hidden rounded-2xl border border-slate-800/80 bg-slate-900/60 p-6 backdrop-blur transition-all hover:border-amber-500/30 hover:bg-slate-900"
                            >
                                <div className="pointer-events-none absolute inset-0 opacity-0 transition-opacity group-hover:opacity-100 bg-gradient-to-br from-amber-500/5 to-transparent" />
                                <div className="mb-4 inline-flex h-11 w-11 items-center justify-center rounded-xl bg-amber-500/10 ring-1 ring-amber-500/20">
                                    <Icon className="h-5 w-5 text-amber-400" />
                                </div>
                                <h3 className="mb-1.5 text-base font-bold text-white">{title}</h3>
                                <p className="text-sm leading-relaxed text-slate-400">{desc}</p>
                            </div>
                        ))}
                    </div>
                </div>
            </section>

            {/* ── PWA CALLOUT ── */}
            <section className="py-16 px-4">
                <div className="mx-auto max-w-3xl rounded-3xl border border-slate-800/80 bg-gradient-to-br from-slate-900 to-slate-900/60 p-8 sm:p-12 text-center backdrop-blur">
                    <div className="mb-4 inline-flex h-14 w-14 items-center justify-center rounded-2xl bg-emerald-500/10 ring-1 ring-emerald-500/20">
                        <Smartphone className="h-7 w-7 text-emerald-400" />
                    </div>
                    <h2 className="mb-3 text-2xl font-bold sm:text-3xl">
                        Works as a native app
                    </h2>
                    <p className="text-slate-400 max-w-lg mx-auto leading-relaxed">
                        Install Hisabe directly on your Android or iOS home screen. It works offline and feels just like a native app — no app store needed.
                    </p>
                    <div className="mt-5 inline-flex items-center gap-2 rounded-full border border-emerald-500/30 bg-emerald-500/10 px-4 py-1.5 text-sm font-medium text-emerald-300">
                        <Shield className="h-4 w-4" />
                        Offline-ready Progressive Web App
                    </div>
                </div>
            </section>

            {/* ── CTA ── */}
            <section className="relative py-24 px-4 text-center">
                <HisabeLogoMark size={64} className="mx-auto mb-6 shadow-2xl shadow-amber-500/10" />
                <h2 className="mx-auto max-w-2xl text-3xl font-extrabold tracking-tight sm:text-4xl">
                    Start tracking your finances{' '}
                    <span className="text-amber-400">today</span>
                </h2>
                <p className="mt-4 text-slate-400">
                    Free, private, and built for Ethiopia. No credit card required.
                </p>
                <div className="mt-8 flex flex-col items-center gap-4 sm:flex-row sm:justify-center">
                    <Link
                        href="/sign-up"
                        className="group flex items-center gap-2 rounded-xl bg-gradient-to-r from-amber-500 to-amber-600 px-8 py-4 text-base font-bold text-slate-950 shadow-xl shadow-amber-500/25 transition-all hover:from-amber-400 hover:to-amber-500 hover:-translate-y-0.5"
                    >
                        Create Free Account
                        <ArrowRight className="h-5 w-5 transition-transform group-hover:translate-x-1" />
                    </Link>
                    <Link
                        href="/sign-in"
                        className="text-sm font-medium text-slate-400 underline-offset-4 hover:text-amber-400 hover:underline transition-colors"
                    >
                        Already have an account? Sign in
                    </Link>
                </div>
            </section>

            {/* ── FOOTER ── */}
            <footer className="border-t border-slate-800/60 py-8 px-4 text-center text-sm text-slate-500">
                <div className="flex items-center justify-center gap-2 mb-2">
                    <HisabeLogoMark size={20} />
                    <span className="font-semibold text-slate-300">
                        Hisabe <span className="text-amber-400">ሒሳብ</span>
                    </span>
                </div>
                <p>Ethiopian Personal Finance — ለኢትዮጵያ ፋይናንስ</p>
            </footer>
        </div>
    )
}