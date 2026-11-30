
import { sql } from './src/lib/db';

async function main() {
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
        console.log(`  ${c.column_name} (${c.data_type}, nullable: ${c.is_nullable})`);
      }
    } catch (e) {
      console.log(`Table ${t} error:`, e.message);
    }
  }
  process.exit(0);
}
main();
