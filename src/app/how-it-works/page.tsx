'use client'

import React from 'react'
import Link from 'next/link'
import { HisabeLogoMark } from '@/components/layout/HisabeLogo'
import {
    Wallet,
    ArrowDownRight,
    ArrowUpRight,
    ArrowRightLeft,
    ShieldCheck,
    Smartphone,
    CheckCircle2,
    XCircle,
    PiggyBank,
    PieChart,
    BarChart3,
    Eye,
    ArrowRight,
    Sparkles,
    Coins,
    MessageSquare,
    Check,
    Layers,
    Lock,
} from 'lucide-react'

export default function HowItWorksPage() {
    return (
        <div className="min-h-screen bg-background text-foreground transition-colors selection:bg-emerald-500/20">
            {/* Top Navigation */}
            <header className="sticky top-0 z-40 border-b border-border bg-background/95 backdrop-blur-md">
                <div className="max-w-6xl mx-auto px-4 sm:px-6 h-16 flex items-center justify-between">
                    <Link href="/" className="flex items-center gap-2.5">
                        <HisabeLogoMark size={32} />
                        <span className="font-bold text-lg tracking-tight text-foreground">
                            HISABE <span className="text-emerald-500 text-sm font-normal">ሒሳብ</span>
                        </span>
                    </Link>

                    <div className="flex items-center gap-3">
                        <Link
                            href="/sign-in"
                            className="text-xs sm:text-sm font-medium text-muted-foreground hover:text-foreground transition-colors px-3 py-1.5"
                        >
                            Sign In
                        </Link>
                        <Link
                            href="/sign-up"
                            className="text-xs sm:text-sm font-semibold bg-primary text-primary-foreground hover:bg-primary/90 px-4 py-2 rounded-xl transition-all shadow-sm"
                        >
                            Get Started Free
                        </Link>
                    </div>
                </div>
            </header>

            <main className="max-w-5xl mx-auto px-4 sm:px-6 py-12 sm:py-20 space-y-20">
                {/* Hero Section */}
                <section className="text-center space-y-5 max-w-3xl mx-auto">
                    <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-emerald-500/10 border border-emerald-500/20 text-emerald-600 dark:text-emerald-400 text-xs font-semibold">
                        <Sparkles className="w-3.5 h-3.5" />
                        Simple, Honest Personal Finance for Ethiopia
                    </div>
                    <h1 className="text-3xl sm:text-5xl font-extrabold tracking-tight text-foreground leading-tight">
                        How <span className="text-emerald-600 dark:text-emerald-400">HISABE</span> Works
                    </h1>
                    <p className="text-base sm:text-lg text-muted-foreground leading-relaxed">
                        HISABE is your personal money companion. It helps you track cash in your pocket, mobile money like Telebirr, and bank accounts — all in Ethiopian Birr, without sharing your bank passwords or sensitive information.
                    </p>
                    <div className="pt-2 flex flex-wrap items-center justify-center gap-3">
                        <Link
                            href="/sign-up"
                            className="inline-flex items-center gap-2 bg-primary text-primary-foreground font-semibold px-6 py-3 rounded-xl hover:bg-primary/90 transition-all shadow-md text-sm"
                        >
                            <span>Start Using HISABE</span>
                            <ArrowRight className="w-4 h-4" />
                        </Link>
                        <a
                            href="#step-by-step"
                            className="inline-flex items-center gap-2 border border-border bg-card hover:bg-accent/40 text-foreground font-medium px-5 py-3 rounded-xl transition-all text-sm"
                        >
                            See the 4-Step Journey
                        </a>
                    </div>
                </section>

                {/* 3 Core Principles */}
                <section className="grid grid-cols-1 md:grid-cols-3 gap-6">
                    <div className="p-6 rounded-2xl border border-border bg-card shadow-sm space-y-3">
                        <div className="w-12 h-12 rounded-xl bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 flex items-center justify-center">
                            <ShieldCheck className="w-6 h-6" />
                        </div>
                        <h3 className="font-bold text-base text-foreground">1. No Bank Passwords Needed</h3>
                        <p className="text-xs sm:text-sm text-muted-foreground leading-relaxed">
                            HISABE does not connect directly to bank servers and never asks for PINs, card CVVs, or login credentials. Your money is 100% safe.
                        </p>
                    </div>

                    <div className="p-6 rounded-2xl border border-border bg-card shadow-sm space-y-3">
                        <div className="w-12 h-12 rounded-xl bg-blue-500/10 text-blue-600 dark:text-blue-400 flex items-center justify-center">
                            <Coins className="w-6 h-6" />
                        </div>
                        <h3 className="font-bold text-base text-foreground">2. Add Money Yourself</h3>
                        <p className="text-xs sm:text-sm text-muted-foreground leading-relaxed">
                            You can record cash, salary, food, rent, or bus fare in 5 seconds. Perfect for daily cash transactions that banks don&apos;t see.
                        </p>
                    </div>

                    <div className="p-6 rounded-2xl border border-border bg-card shadow-sm space-y-3">
                        <div className="w-12 h-12 rounded-xl bg-purple-500/10 text-purple-600 dark:text-purple-400 flex items-center justify-center">
                            <Smartphone className="w-6 h-6" />
                        </div>
                        <h3 className="font-bold text-base text-foreground">3. Optional Bank SMS Reader</h3>
                        <p className="text-xs sm:text-sm text-muted-foreground leading-relaxed">
                            On Android, HISABE can optionally read official SMS alerts from supported banks and ask you to Confirm or Reject each transaction.
                        </p>
                    </div>
                </section>

                {/* Step-by-Step User Journey */}
                <section id="step-by-step" className="space-y-10">
                    <div className="text-center space-y-2">
                        <h2 className="text-2xl sm:text-3xl font-bold text-foreground">
                            The Step-by-Step Experience
                        </h2>
                        <p className="text-sm text-muted-foreground">
                            From your first minute to total clarity over your finances.
                        </p>
                    </div>

                    <div className="space-y-6">
                        {/* Step 1 */}
                        <div className="p-6 sm:p-8 rounded-2xl border border-border bg-card shadow-sm grid grid-cols-1 md:grid-cols-12 gap-6 items-center">
                            <div className="md:col-span-1 flex items-center justify-center">
                                <div className="w-10 h-10 rounded-full bg-emerald-500 text-white font-extrabold flex items-center justify-center text-sm shadow-sm">
                                    1
                                </div>
                            </div>
                            <div className="md:col-span-7 space-y-2">
                                <h3 className="text-lg font-bold text-foreground">Add Your Money Accounts</h3>
                                <p className="text-xs sm:text-sm text-muted-foreground leading-relaxed">
                                    Start by adding the places where you keep money. This can be your physical cash wallet, your Telebirr balance, CBE, Awash, Dashen, or any other bank. You choose what accounts you want to track.
                                </p>
                                <div className="pt-2 flex flex-wrap gap-2 text-xs text-muted-foreground">
                                    <span className="px-2.5 py-1 rounded-md bg-accent/60 border border-border">Cash Wallet</span>
                                    <span className="px-2.5 py-1 rounded-md bg-accent/60 border border-border">Telebirr & CBE Birr</span>
                                    <span className="px-2.5 py-1 rounded-md bg-accent/60 border border-border">Bank Accounts (CBE, Awash, Dashen...)</span>
                                </div>
                            </div>
                            <div className="md:col-span-4 p-4 rounded-xl bg-accent/30 border border-border text-xs space-y-2">
                                <p className="font-semibold text-foreground flex items-center gap-1.5">
                                    <Check className="w-4 h-4 text-emerald-500" />
                                    No Bank Link Required
                                </p>
                                <p className="text-muted-foreground">
                                    You don&apos;t need to link bank APIs or give account access. Simply name the account and enter your starting balance.
                                </p>
                            </div>
                        </div>

                        {/* Step 2 */}
                        <div className="p-6 sm:p-8 rounded-2xl border border-border bg-card shadow-sm grid grid-cols-1 md:grid-cols-12 gap-6 items-center">
                            <div className="md:col-span-1 flex items-center justify-center">
                                <div className="w-10 h-10 rounded-full bg-emerald-500 text-white font-extrabold flex items-center justify-center text-sm shadow-sm">
                                    2
                                </div>
                            </div>
                            <div className="md:col-span-7 space-y-2">
                                <h3 className="text-lg font-bold text-foreground">Record Money Yourself (Income, Expense, Transfer)</h3>
                                <p className="text-xs sm:text-sm text-muted-foreground leading-relaxed">
                                    Whenever money enters or leaves your hand, record it with a few taps:
                                </p>
                                <div className="grid grid-cols-1 sm:grid-cols-3 gap-2 pt-2">
                                    <div className="p-2.5 rounded-lg border border-border bg-accent/20">
                                        <p className="font-bold text-xs text-emerald-600 dark:text-emerald-400 flex items-center gap-1">
                                            <ArrowDownRight className="w-3.5 h-3.5" /> Income
                                        </p>
                                        <p className="text-[11px] text-muted-foreground mt-1">Salary, sales, remittances.</p>
                                    </div>
                                    <div className="p-2.5 rounded-lg border border-border bg-accent/20">
                                        <p className="font-bold text-xs text-rose-600 dark:text-rose-400 flex items-center gap-1">
                                            <ArrowUpRight className="w-3.5 h-3.5" /> Expense
                                        </p>
                                        <p className="text-[11px] text-muted-foreground mt-1">Food, taxi, rent, bills.</p>
                                    </div>
                                    <div className="p-2.5 rounded-lg border border-border bg-accent/20">
                                        <p className="font-bold text-xs text-blue-600 dark:text-blue-400 flex items-center gap-1">
                                            <ArrowRightLeft className="w-3.5 h-3.5" /> Transfer
                                        </p>
                                        <p className="text-[11px] text-muted-foreground mt-1">Move cash from bank to Telebirr.</p>
                                    </div>
                                </div>
                            </div>
                            <div className="md:col-span-4 p-4 rounded-xl bg-accent/30 border border-border text-xs space-y-2">
                                <p className="font-semibold text-foreground flex items-center gap-1.5">
                                    <Check className="w-4 h-4 text-emerald-500" />
                                    Works 100% Offline
                                </p>
                                <p className="text-muted-foreground">
                                    Record expenses anywhere — even in basements or without mobile data. Mobile syncs automatically when reconnected.
                                </p>
                            </div>
                        </div>

                        {/* Step 3 */}
                        <div className="p-6 sm:p-8 rounded-2xl border border-border bg-card shadow-sm grid grid-cols-1 md:grid-cols-12 gap-6 items-center">
                            <div className="md:col-span-1 flex items-center justify-center">
                                <div className="w-10 h-10 rounded-full bg-emerald-500 text-white font-extrabold flex items-center justify-center text-sm shadow-sm">
                                    3
                                </div>
                            </div>
                            <div className="md:col-span-7 space-y-2">
                                <div className="inline-flex items-center gap-1.5 px-2 py-0.5 rounded text-[10px] font-bold bg-amber-500/10 text-amber-600 dark:text-amber-400 border border-amber-500/20">
                                    Optional • Android Only
                                </div>
                                <h3 className="text-lg font-bold text-foreground">How Bank SMS Scanning Works</h3>
                                <p className="text-xs sm:text-sm text-muted-foreground leading-relaxed">
                                    If you receive SMS transaction notifications from supported Ethiopian banks, the HISABE Android app can read the text alert to save you from typing.
                                </p>
                                <ul className="space-y-1.5 text-xs text-muted-foreground pt-1">
                                    <li className="flex items-center gap-2">
                                        <CheckCircle2 className="w-3.5 h-3.5 text-emerald-500 shrink-0" />
                                        <span>Only scans messages from your selected registered bank accounts.</span>
                                    </li>
                                    <li className="flex items-center gap-2">
                                        <CheckCircle2 className="w-3.5 h-3.5 text-emerald-500 shrink-0" />
                                        <span>Never modifies your actual bank account or sends SMS on your behalf.</span>
                                    </li>
                                    <li className="flex items-center gap-2">
                                        <CheckCircle2 className="w-3.5 h-3.5 text-emerald-500 shrink-0" />
                                        <span>Shows a review card: you can <strong>Confirm</strong> to add or <strong>Reject</strong> to ignore.</span>
                                    </li>
                                </ul>
                            </div>
                            <div className="md:col-span-4 p-4 rounded-xl bg-accent/30 border border-border text-xs space-y-2">
                                <p className="font-semibold text-foreground flex items-center gap-1.5">
                                    <Check className="w-4 h-4 text-emerald-500" />
                                    You Stay in Control
                                </p>
                                <p className="text-muted-foreground">
                                    No SMS is added automatically without your confirmation. If you don&apos;t want SMS reading, simply keep it turned off.
                                </p>
                            </div>
                        </div>

                        {/* Step 4 */}
                        <div className="p-6 sm:p-8 rounded-2xl border border-border bg-card shadow-sm grid grid-cols-1 md:grid-cols-12 gap-6 items-center">
                            <div className="md:col-span-1 flex items-center justify-center">
                                <div className="w-10 h-10 rounded-full bg-emerald-500 text-white font-extrabold flex items-center justify-center text-sm shadow-sm">
                                    4
                                </div>
                            </div>
                            <div className="md:col-span-7 space-y-2">
                                <h3 className="text-lg font-bold text-foreground">Budgets, Savings & Simple Reports</h3>
                                <p className="text-xs sm:text-sm text-muted-foreground leading-relaxed">
                                    Watch your money grow and eliminate financial stress with dedicated tools:
                                </p>
                                <div className="grid grid-cols-1 sm:grid-cols-3 gap-2 pt-2">
                                    <div className="p-2.5 rounded-lg border border-border bg-accent/20">
                                        <p className="font-bold text-xs text-foreground flex items-center gap-1">
                                            <PieChart className="w-3.5 h-3.5 text-emerald-500" /> Category Budgets
                                        </p>
                                        <p className="text-[11px] text-muted-foreground mt-1">Set monthly limits for food and rent.</p>
                                    </div>
                                    <div className="p-2.5 rounded-lg border border-border bg-accent/20">
                                        <p className="font-bold text-xs text-foreground flex items-center gap-1">
                                            <PiggyBank className="w-3.5 h-3.5 text-purple-500" /> Savings Goals
                                        </p>
                                        <p className="text-[11px] text-muted-foreground mt-1">Track wedding, emergency, or car funds.</p>
                                    </div>
                                    <div className="p-2.5 rounded-lg border border-border bg-accent/20">
                                        <p className="font-bold text-xs text-foreground flex items-center gap-1">
                                            <BarChart3 className="w-3.5 h-3.5 text-blue-500" /> Clear Insights
                                        </p>
                                        <p className="text-[11px] text-muted-foreground mt-1">Understand your total income vs expenses.</p>
                                    </div>
                                </div>
                            </div>
                            <div className="md:col-span-4 p-4 rounded-xl bg-accent/30 border border-border text-xs space-y-2">
                                <p className="font-semibold text-foreground flex items-center gap-1.5">
                                    <Eye className="w-4 h-4 text-emerald-500" />
                                    Privacy Shield
                                </p>
                                <p className="text-muted-foreground">
                                    Tap the eye toggle anytime to hide all money amounts as <code>ETB ••••••</code> in public.
                                </p>
                            </div>
                        </div>
                    </div>
                </section>

                {/* FAQ Section */}
                <section className="space-y-6 max-w-3xl mx-auto">
                    <h2 className="text-2xl font-bold text-center text-foreground">Frequently Asked Questions</h2>
                    <div className="space-y-4">
                        <div className="p-5 rounded-xl border border-border bg-card">
                            <h4 className="font-bold text-sm text-foreground">Do I need to connect my bank account to use HISABE?</h4>
                            <p className="text-xs sm:text-sm text-muted-foreground mt-1.5 leading-relaxed">
                                No! Most users add transactions themselves in seconds. You can track cash, Telebirr, and bank accounts completely manually without ever connecting any bank.
                            </p>
                        </div>

                        <div className="p-5 rounded-xl border border-border bg-card">
                            <h4 className="font-bold text-sm text-foreground">Can HISABE take money from my bank account?</h4>
                            <p className="text-xs sm:text-sm text-muted-foreground mt-1.5 leading-relaxed">
                                Never. HISABE does not have banking authorization or access to your funds. It is strictly an accounting and bookkeeping tool that helps you calculate and track what you spend.
                            </p>
                        </div>

                        <div className="p-5 rounded-xl border border-border bg-card">
                            <h4 className="font-bold text-sm text-foreground">Can I use both the Web app and Mobile app?</h4>
                            <p className="text-xs sm:text-sm text-muted-foreground mt-1.5 leading-relaxed">
                                Yes. When you log in with your email or Google account, your accounts, transactions, budgets, and savings are securely synchronized across your devices.
                            </p>
                        </div>
                    </div>
                </section>

                {/* Final Call to Action */}
                <section className="text-center p-8 sm:p-12 rounded-3xl bg-emerald-600 dark:bg-emerald-700 text-white space-y-5 shadow-lg">
                    <h2 className="text-2xl sm:text-4xl font-extrabold tracking-tight">
                        Take Control of Your Money Today
                    </h2>
                    <p className="text-sm sm:text-base text-emerald-100 max-w-xl mx-auto">
                        Join thousands of Ethiopians tracking their Birr easily, securely, and privately.
                    </p>
                    <div className="pt-2 flex flex-wrap items-center justify-center gap-3">
                        <Link
                            href="/sign-up"
                            className="bg-white text-emerald-800 font-bold px-6 py-3 rounded-xl hover:bg-emerald-50 transition-all shadow-md text-sm"
                        >
                            Create Free Account
                        </Link>
                        <Link
                            href="/sign-in"
                            className="border border-emerald-400 bg-emerald-700 hover:bg-emerald-800 text-white font-medium px-5 py-3 rounded-xl transition-all text-sm"
                        >
                            Sign In to Existing Account
                        </Link>
                    </div>
                </section>
            </main>

            {/* Footer */}
            <footer className="border-t border-border py-8 text-center text-xs text-muted-foreground">
                <p>© {new Date().getFullYear()} HISABE (ሒሳብ). Built with ❤️ for financial freedom in Ethiopia.</p>
            </footer>
        </div>
    )
}
