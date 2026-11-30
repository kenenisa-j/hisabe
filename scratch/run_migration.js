
const fs = require('fs');
const dotenv = require('dotenv');

const envConfig = dotenv.parse(fs.readFileSync('.env.local'));
for (const k in envConfig) process.env[k] = envConfig[k];

const { neon } = require('@neondatabase/serverless');
const sql = neon(process.env.DATABASE_URL);

async function migrate() {
  console.log("Applying sync columns migrations...");
  
  await sql`ALTER TABLE transactions ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();`;
  await sql`ALTER TABLE transactions ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMP WITH TIME ZONE;`;

  await sql`ALTER TABLE accounts ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMP WITH TIME ZONE;`;
  
  await sql`ALTER TABLE budgets ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMP WITH TIME ZONE;`;

  await sql`ALTER TABLE savings_goals ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMP WITH TIME ZONE;`;

  await sql`ALTER TABLE debts ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMP WITH TIME ZONE;`;

  await sql`ALTER TABLE categories ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();`;
  await sql`ALTER TABLE categories ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMP WITH TIME ZONE;`;

  await sql`
    CREATE TABLE IF NOT EXISTS savings_contributions (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id VARCHAR NOT NULL,
      goal_id UUID NOT NULL,
      account_id UUID NOT NULL,
      amount NUMERIC(14, 2) NOT NULL,
      note TEXT,
      contribution_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
      created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
      updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
      deleted_at TIMESTAMP WITH TIME ZONE
    );
  `;

  // Create indexes for fast timestamp delta queries
  await sql`CREATE INDEX IF NOT EXISTS idx_transactions_sync ON transactions(user_id, updated_at, deleted_at);`;
  await sql`CREATE INDEX IF NOT EXISTS idx_accounts_sync ON accounts(user_id, updated_at, deleted_at);`;
  await sql`CREATE INDEX IF NOT EXISTS idx_budgets_sync ON budgets(user_id, updated_at, deleted_at);`;
  await sql`CREATE INDEX IF NOT EXISTS idx_savings_goals_sync ON savings_goals(user_id, updated_at, deleted_at);`;
  await sql`CREATE INDEX IF NOT EXISTS idx_debts_sync ON debts(user_id, updated_at, deleted_at);`;
  await sql`CREATE INDEX IF NOT EXISTS idx_contributions_sync ON savings_contributions(user_id, updated_at, deleted_at);`;

  console.log("Migration successful!");
}

migrate().then(() => process.exit(0)).catch(e => { console.error("Migration error:", e); process.exit(1); });
