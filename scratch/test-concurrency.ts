import { neon } from '@neondatabase/serverless'

const testUrl = process.env.TEST_DATABASE_URL || 'postgresql://neondb_owner:npg_po6ROt9CNhdf@ep-flat-brook-b5fdbyiu.c-7.us-east-2.aws.neon.tech/hisabe_test?sslmode=require'
const sql = neon(testUrl)

async function test() {
  console.log('Testing constraint violation rollback...')

  const testUserId = 'test_usr_concurrency'
  const testAccId = '00000000-0000-4000-e000-000000000001'

  // 1. Ensure test constraint exists
  await sql`ALTER TABLE accounts DROP CONSTRAINT IF EXISTS chk_accounts_allow_overdraft`
  await sql`ALTER TABLE accounts ADD CONSTRAINT chk_accounts_allow_overdraft CHECK (allow_overdraft = TRUE OR balance >= 0)`

  // 2. Setup test account with balance 100
  await sql`INSERT INTO profiles (id, email, full_name, default_currency) VALUES (${testUserId}, 'c@test.local', 'Concurrency', 'ETB') ON CONFLICT (id) DO NOTHING`
  await sql`DELETE FROM accounts WHERE id = ${testAccId}`
  await sql`DELETE FROM transactions WHERE user_id = ${testUserId}`
  await sql`INSERT INTO accounts (id, user_id, name, type, currency, balance, allow_overdraft) VALUES (${testAccId}, ${testUserId}, 'Conc Acc', 'bank', 'ETB', 100.00, false)`

  // 3. Attempt transaction: lock, insert txn, update balance to 100 - 150 = -50 (violating constraint)
  let threw = false
  try {
    await sql.transaction([
      sql`SELECT id, balance, allow_overdraft FROM accounts WHERE id = ${testAccId} AND user_id = ${testUserId} FOR UPDATE`,
      sql`INSERT INTO transactions (user_id, account_id, amount, base_amount_etb, type, transaction_date) VALUES (${testUserId}, ${testAccId}, 150.00, 150.00, 'expense', CURRENT_DATE)`,
      sql`UPDATE accounts SET balance = balance - 150.00, updated_at = NOW() WHERE id = ${testAccId} AND user_id = ${testUserId}`
    ])
  } catch (err: any) {
    threw = true
    console.log('Caught expected error:', err.code, err.message)
  }

  // 4. Check whether transaction was rolled back!
  const [acc] = await sql`SELECT balance FROM accounts WHERE id = ${testAccId}`
  const txns = await sql`SELECT count(*) FROM transactions WHERE user_id = ${testUserId}`

  console.log('Account balance after failed attempt:', acc.balance, '(expected 100.00)')
  console.log('Transactions count after failed attempt:', txns[0].count, '(expected 0)')

  // 5. Cleanup
  await sql`DELETE FROM transactions WHERE user_id = ${testUserId}`
  await sql`DELETE FROM accounts WHERE id = ${testAccId}`
  await sql`DELETE FROM profiles WHERE id = ${testUserId}`
  await sql`ALTER TABLE accounts DROP CONSTRAINT IF EXISTS chk_accounts_allow_overdraft`

  if (threw && parseFloat(acc.balance) === 100 && parseInt(txns[0].count) === 0) {
    console.log('SUCCESS: Full atomic rollback verified on constraint violation!')
  } else {
    console.log('FAILURE: Invariants not preserved!')
  }
}

test().catch(console.error)
