const { Pool } = require('pg');
const pool = new Pool({
  connectionString: 'postgres://postgres:postgres@localhost:5432/propadmin'
});
async function main() {
  const client = await pool.connect();
  try {
    const result = await client.query(`
      SELECT column_name, data_type 
      FROM information_schema.columns 
      WHERE table_name = 'properties'
    `);
    console.log(result.rows);
  } finally {
    client.release();
    pool.end();
  }
}
main().catch(console.error);
