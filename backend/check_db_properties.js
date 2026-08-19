const { Pool } = require('pg');
const pool = new Pool({
  connectionString: process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5432/propadmin',
});

async function check() {
  try {
    const props = await pool.query(`
      SELECT p.id, p.name, p.status, p.verification_status, p.created_at, 
             COUNT(u.id) as unit_count,
             ARRAY_AGG(u.status) as unit_statuses
      FROM properties p
      LEFT JOIN units u ON u.property_id = p.id
      GROUP BY p.id, p.name, p.status, p.verification_status, p.created_at
      ORDER BY p.created_at DESC;
    `);
    console.log("PROPERTIES IN DB:", JSON.stringify(props.rows, null, 2));

    const saved = await pool.query(`
      SELECT * FROM saved_properties;
    `);
    console.log("SAVED PROPERTIES IN DB:", JSON.stringify(saved.rows, null, 2));
  } catch (err) {
    console.error("DB ERROR:", err);
  } finally {
    pool.end();
  }
}
check();
