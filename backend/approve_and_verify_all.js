const { Pool } = require('pg');
const pool = new Pool({
  connectionString: process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5432/propadmin',
});

async function run() {
  try {
    // 1. Approve all properties except explicitly rejected ones
    const updateRes = await pool.query(`
      UPDATE properties 
      SET status = 'active', verification_status = 'approved'
      WHERE verification_status != 'rejected' AND status != 'archived';
    `);
    console.log(`Updated ${updateRes.rowCount} properties to active and approved!`);

    // 2. Query search result simulation
    const searchRes = await pool.query(`
      SELECT 
        p.id,
        p.name as title,
        COALESCE(p.address_line1, p.city, 'Unknown Address') as location,
        COALESCE(u.id, p.id) as unit_id,
        COALESCE(u.unit_number, '1') as unit_number,
        COALESCE(u.bedrooms, 1) as bedrooms,
        COALESCE(u.bathrooms, 1) as bathrooms,
        COALESCE(u.square_feet, 800) as square_feet,
        COALESCE(u.rent_amount, 1200) as rent_amount,
        COALESCE(u.status, 'vacant') as unit_status
      FROM properties p
      LEFT JOIN LATERAL (
        SELECT * FROM units 
        WHERE property_id = p.id 
        ORDER BY rent_amount ASC 
        LIMIT 1
      ) u ON true
      WHERE p.status = 'active' AND p.verification_status = 'approved'
      ORDER BY p.created_at DESC;
    `);

    console.log(`\n=== Total properties returned for Tenant: ${searchRes.rows.length} ===`);
    searchRes.rows.forEach((r, i) => {
      console.log(`${i + 1}. [${r.title}] (ID: ${r.id}) - Location: ${r.location} - Rent: $${r.rent_amount}`);
    });

  } catch (err) {
    console.error("Migration Error:", err);
  } finally {
    pool.end();
  }
}
run();
