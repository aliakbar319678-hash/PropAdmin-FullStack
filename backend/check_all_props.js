const { Pool } = require('pg');
const pool = new Pool({
  connectionString: process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5432/propadmin',
});

async function check() {
  try {
    const props = await pool.query(`
      SELECT p.id, p.name, p.status, p.verification_status, p.created_at, p.landlord_id,
             u.id as unit_id, u.status as unit_status, u.rent_amount, u.unit_number
      FROM properties p
      LEFT JOIN units u ON u.property_id = p.id
      ORDER BY p.created_at DESC;
    `);
    console.log("ALL PROPERTIES IN DB WITH UNITS:");
    props.rows.forEach(r => {
      console.log(`- [${r.verification_status} / ${r.status}] Name: "${r.name}", PropId: ${r.id}, UnitId: ${r.unit_id}, UnitStatus: ${r.unit_status}, Rent: ${r.rent_amount}`);
    });
  } catch (err) {
    console.error("DB ERROR:", err);
  } finally {
    pool.end();
  }
}
check();
