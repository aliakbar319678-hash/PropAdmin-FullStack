const { Pool } = require('pg');
const pool = new Pool({
  connectionString: 'postgres://postgres:postgres@localhost:5432/propadmin'
});
async function main() {
  const client = await pool.connect();
  try {
    const result = await client.query(`
      SELECT id, verification_status, rejection_reason, rejection_history
      FROM properties 
      WHERE verification_status = 'rejected'
      LIMIT 1
    `);
    console.log(JSON.stringify(result.rows, null, 2));
  } finally {
    client.release();
    pool.end();
  }
}
main().catch(console.error);
