import { sql } from '../src/lib/db'
import { ensureTablesExist } from '../src/lib/db/init-db'

async function checkFeedback() {
    await ensureTablesExist()
    const rows = await sql`SELECT * FROM user_feedback ORDER BY created_at DESC LIMIT 10;`
    console.log('Total feedback rows:', rows.length)
    console.log(JSON.stringify(rows, null, 2))
    process.exit(0)
}

checkFeedback().catch(err => {
    console.error(err)
    process.exit(1)
})
