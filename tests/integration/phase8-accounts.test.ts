/**
 * Phase 8 Accounts Integration Tests - Hisabe
 *
 * Verifies all requirements of Phase 8:
 * Step 8.1 — Accounts list with support for Cash, Bank, Mobile Money, Savings
 * Step 8.2 — Display balances (name, type, balance, currency)
 * Step 8.3 — Account creation with validated details
 * Step 8.4 — Account editing (updating permitted info)
 * Step 8.5 — Account deactivation (preserving financial history)
 * Step 8.6 — Atomic transfers between accounts (all-or-nothing balance deduction & credit)
 * Step 8.7 — Test account behavior: verify balances before and after transactions & transfers
 *
 * Runner:
 *   npx tsx --test tests/integration/phase8-accounts.test.ts
 */

import '../helpers/preload'
import { describe, it, before, after } from 'node:test'
import assert from 'node:assert/strict'
import { assertDatabaseIsolation } from '../helpers/db-guard'

let sql: typeof import('@/lib/db').sql
let getAccounts: typeof import('@/services/account-service').getAccounts
let createAccount: typeof import('@/services/account-service').createAccount
let updateAccount: typeof import('@/services/account-service').updateAccount
let getAccountById: typeof import('@/services/account-service').getAccountById
let executeTransfer: typeof import('@/services/transfer-service').executeTransfer
let createTransaction: typeof import('@/services/transaction-service').createTransaction

const USER_P8 = 'test_usr_p8_accounts'

async function cleanupPhase8Fixtures() {
    if (!sql) return
    try {
        await sql`DELETE FROM transactions WHERE user_id = ${USER_P8}`
        await sql`DELETE FROM transfers WHERE user_id = ${USER_P8}`
        await sql`DELETE FROM accounts WHERE user_id = ${USER_P8}`
        await sql`DELETE FROM categories WHERE user_id = ${USER_P8}`
        await sql`DELETE FROM profiles WHERE id = ${USER_P8}`
    } catch {
        // Ignored
    }
}

describe('Phase 8 — Accounts Integration Tests', () => {
    before(async () => {
        await assertDatabaseIsolation()
        sql = (await import('@/lib/db')).sql
        const accountService = await import('@/services/account-service')
        getAccounts = accountService.getAccounts
        createAccount = accountService.createAccount
        updateAccount = accountService.updateAccount
        getAccountById = accountService.getAccountById
        executeTransfer = (await import('@/services/transfer-service')).executeTransfer
        createTransaction = (await import('@/services/transaction-service')).createTransaction

        await cleanupPhase8Fixtures()

        // Seed test user profile
        await sql`
            INSERT INTO profiles (id, email, full_name, default_currency)
            VALUES (${USER_P8}, 'user_p8@test.local', 'Phase 8 User', 'ETB')
            ON CONFLICT (id) DO NOTHING
        `
    })

    after(async () => {
        await cleanupPhase8Fixtures()
    })

    it('Step 8.1 & 8.3 — Create accounts supporting Cash, Bank, Mobile Money, and Savings', async () => {
        const cashAcc = await createAccount(USER_P8, {
            name: 'Daily Wallet',
            type: 'cash',
            balance: 1500.0,
            currency: 'ETB',
        })
        assert.equal(cashAcc.name, 'Daily Wallet')
        assert.equal(cashAcc.type, 'cash')
        assert.equal(cashAcc.balance, 1500.0)

        const bankAcc = await createAccount(USER_P8, {
            name: 'CBE Commercial',
            type: 'bank',
            balance: 25000.0,
            currency: 'ETB',
        })
        assert.equal(bankAcc.name, 'CBE Commercial')
        assert.equal(bankAcc.type, 'bank')
        assert.equal(bankAcc.balance, 25000.0)

        const mobileAcc = await createAccount(USER_P8, {
            name: 'Telebirr Regular',
            type: 'mobile_money',
            balance: 3200.0,
            currency: 'ETB',
        })
        assert.equal(mobileAcc.name, 'Telebirr Regular')
        assert.equal(mobileAcc.type, 'mobile_money')
        assert.equal(mobileAcc.balance, 3200.0)

        const savingsAcc = await createAccount(USER_P8, {
            name: 'Emergency Fund',
            type: 'savings',
            balance: 50000.0,
            currency: 'ETB',
        })
        assert.equal(savingsAcc.name, 'Emergency Fund')
        assert.equal(savingsAcc.type, 'savings')
        assert.equal(savingsAcc.balance, 50000.0)
    })

    it('Step 8.2 — Display balances: query active accounts list with authoritative balances', async () => {
        const accounts = await getAccounts(USER_P8, false)
        assert.equal(accounts.length, 4)

        const types = accounts.map((a) => a.type)
        assert.ok(types.includes('cash'))
        assert.ok(types.includes('bank'))
        assert.ok(types.includes('mobile_money'))
        assert.ok(types.includes('savings'))

        const totalBalance = accounts.reduce((sum, a) => sum + a.balance, 0)
        assert.equal(totalBalance, 1500 + 25000 + 3200 + 50000)
    })

    it('Step 8.4 — Account editing: updates permitted fields without altering balances', async () => {
        const accounts = await getAccounts(USER_P8, false)
        const bankAcc = accounts.find((a) => a.type === 'bank')!

        const updated = await updateAccount(USER_P8, bankAcc.id, {
            name: 'CBE Platinum Checking',
            currency: 'USD',
        })

        assert.equal(updated.name, 'CBE Platinum Checking')
        assert.equal(updated.currency, 'USD')
        assert.equal(updated.balance, bankAcc.balance, 'Balance must remain unaffected by metadata updates')

        // Revert currency to ETB for consistent transfer calculations
        await updateAccount(USER_P8, bankAcc.id, { currency: 'ETB' })
    })

    it('Step 8.5 — Account deactivation: preserves financial history and removes from active queries', async () => {
        const accounts = await getAccounts(USER_P8, false)
        const cashAcc = accounts.find((a) => a.type === 'cash')!

        // 1. Record a financial transaction on the cash account
        await createTransaction(USER_P8, {
            accountId: cashAcc.id,
            amount: 200,
            type: 'expense',
            description: 'Lunch payment',
            transactionDate: new Date().toISOString().split('T')[0],
        })

        // 2. Deactivate the account (isArchived: true)
        const deactivated = await updateAccount(USER_P8, cashAcc.id, {
            isArchived: true,
        })
        assert.equal(deactivated.is_archived, true)

        // 3. Verify it is excluded from default active list
        const activeOnly = await getAccounts(USER_P8, false)
        assert.ok(!activeOnly.some((a) => a.id === cashAcc.id), 'Deactivated account must be hidden from active list')

        // 4. Verify it is returned when includeArchived = true
        const allAccounts = await getAccounts(USER_P8, true)
        const archivedRecord = allAccounts.find((a) => a.id === cashAcc.id)
        assert.ok(archivedRecord, 'Deactivated account must be present in full query')
        assert.equal(archivedRecord?.is_archived, true)

        // 5. CRITICAL: Financial history must remain intact!
        const [txRow] = await sql`
            SELECT id, amount, description FROM transactions
            WHERE account_id = ${cashAcc.id} AND user_id = ${USER_P8}
        `
        assert.ok(txRow, 'Transaction referencing deactivated account MUST be preserved')
        assert.equal(parseFloat(txRow.amount), 200)

        // 6. Reactivate the account
        const reactivated = await updateAccount(USER_P8, cashAcc.id, {
            isArchived: false,
        })
        assert.equal(reactivated.is_archived, false)

        const activeAgain = await getAccounts(USER_P8, false)
        assert.ok(activeAgain.some((a) => a.id === cashAcc.id), 'Reactivated account must reappear in active list')
    })

    it('Step 8.6 & 8.7 — Atomic transfers: balances verify correctly before, during, and after', async () => {
        const accounts = await getAccounts(USER_P8, false)
        const sourceAcc = accounts.find((a) => a.type === 'bank')!
        const destAcc = accounts.find((a) => a.type === 'mobile_money')!

        const sourceBalBefore = (await getAccountById(USER_P8, sourceAcc.id))!.balance
        const destBalBefore = (await getAccountById(USER_P8, destAcc.id))!.balance

        const transferAmount = 2500.00
        const transferFee = 15.00

        // 1. Execute valid transfer
        const result = await executeTransfer(USER_P8, {
            fromAccountId: sourceAcc.id,
            toAccountId: destAcc.id,
            amount: transferAmount,
            fee: transferFee,
            description: 'Top up mobile money',
        })
        assert.equal(result.success, true)

        // Verify balances after transfer
        const sourceBalAfter = (await getAccountById(USER_P8, sourceAcc.id))!.balance
        const destBalAfter = (await getAccountById(USER_P8, destAcc.id))!.balance

        assert.equal(
            sourceBalAfter,
            sourceBalBefore - transferAmount - transferFee,
            'Source account balance must be deducted by transfer amount + fee'
        )
        assert.equal(
            destBalAfter,
            destBalBefore + transferAmount,
            'Destination account balance must be credited by transfer amount'
        )

        // 2. Verify transfer record was logged in transfers table
        const [transferRecord] = await sql`
            SELECT * FROM transfers
            WHERE from_account_id = ${sourceAcc.id} AND to_account_id = ${destAcc.id}
            ORDER BY created_at DESC LIMIT 1
        `
        assert.ok(transferRecord)
        assert.equal(parseFloat(transferRecord.amount), transferAmount)
        assert.equal(parseFloat(transferRecord.fee), transferFee)

        // 3. Atomicity & Overdraft guard:
        // Attempt transfer exceeding source balance with allow_overdraft = false
        const excessiveAmount = sourceBalAfter + 100000
        await assert.rejects(
            async () => {
                await executeTransfer(USER_P8, {
                    fromAccountId: sourceAcc.id,
                    toAccountId: destAcc.id,
                    amount: excessiveAmount,
                })
            },
            /does not have enough balance|division by zero/i,
            'Must abort transfer when source has insufficient balance'
        )

        // Verify both balances remain COMPLETELY UNCHANGED after rejected transfer
        const sourceBalUnchanged = (await getAccountById(USER_P8, sourceAcc.id))!.balance
        const destBalUnchanged = (await getAccountById(USER_P8, destAcc.id))!.balance

        assert.equal(sourceBalUnchanged, sourceBalAfter, 'Source balance must not change on aborted transfer')
        assert.equal(destBalUnchanged, destBalAfter, 'Destination balance must not change on aborted transfer')
    })

    it('Step 8.7 — Test account behavior: verify balances before and after income and expense transactions', async () => {
        const accounts = await getAccounts(USER_P8, false)
        const targetAcc = accounts.find((a) => a.type === 'savings')!

        const balInitial = (await getAccountById(USER_P8, targetAcc.id))!.balance

        // 1. Income transaction of 10,000 ETB
        await createTransaction(USER_P8, {
            accountId: targetAcc.id,
            amount: 10000.0,
            type: 'income',
            description: 'Annual interest deposit',
            transactionDate: new Date().toISOString().split('T')[0],
        })

        const balAfterIncome = (await getAccountById(USER_P8, targetAcc.id))!.balance
        assert.equal(
            balAfterIncome,
            balInitial + 10000.0,
            'Account balance must reflect exact income credit'
        )

        // 2. Expense transaction of 4,500 ETB
        await createTransaction(USER_P8, {
            accountId: targetAcc.id,
            amount: 4500.0,
            type: 'expense',
            description: 'Emergency repair deduction',
            transactionDate: new Date().toISOString().split('T')[0],
        })

        const balAfterExpense = (await getAccountById(USER_P8, targetAcc.id))!.balance
        assert.equal(
            balAfterExpense,
            balAfterIncome - 4500.0,
            'Account balance must reflect exact expense deduction'
        )
    })
})
