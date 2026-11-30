
const fs = require('fs');
const dotenv = require('dotenv');

const envConfig = dotenv.parse(fs.readFileSync('.env.local'));
for (const k in envConfig) process.env[k] = envConfig[k];

const { neon } = require('@neondatabase/serverless');
const sql = neon(process.env.DATABASE_URL);

async function main() {
  const [res] = await sql`
    SELECT to_regclass('public.savings_contributions') as tbl;
  `;
  console.log("savings_contributions exists?", res.tbl);
}
main().then(() => process.exit(0)).catch(e => { console.error(e); process.exit(1); });
