
const fs = require('fs');
const dotenv = require('dotenv');

// Parse .env.local
const envConfig = dotenv.parse(fs.readFileSync('.env.local'));
for (const k in envConfig) {
  process.env[k] = envConfig[k];
}

const { neon } = require('@neondatabase/serverless');
const sql = neon(process.env.DATABASE_URL);

async function inspect() {
  const tables = ['accounts', 'transactions', 'categories', 'budgets', 'savings_goals', 'debts', 'transfers'];
  for (const t of tables) {
    try {
      const cols = await sql`
        SELECT column_name, data_type, is_nullable
        FROM information_schema.columns
        WHERE table_name = ${t}
        ORDER BY ordinal_position;
      `;
      console.log(`=== TABLE: ${t} ===`);
      for (const c of cols) {
        console.log(`  ${c.column_name} (${c.data_type})`);
      }
    } catch (e) {
      console.log(`Error reading table ${t}:`, e.message);
    }
  }
}

inspect().then(() => process.exit(0)).catch(err => { console.error(err); process.exit(1); });
