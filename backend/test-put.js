const { Pool } = require('pg');
const pool = new Pool({ connectionString: 'postgres://postgres:postgres@localhost:5432/propadmin' });
async function run() {
  const res = await pool.query("UPDATE user_profiles SET legal_first_name = 'a', legal_last_name = 'b', bio = null, updated_at = NOW() WHERE user_id = 20 RETURNING *");
  console.log(res.rows);
  pool.end();
}
run().catch(console.error);
