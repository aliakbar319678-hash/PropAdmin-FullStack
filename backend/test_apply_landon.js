const { Pool } = require('pg');
const jwt = require('jsonwebtoken');

const pool = new Pool({
  connectionString: process.env.DATABASE_URL || 'postgresql://postgres:Aliakbar@localhost:5432/propadmin',
});
const JWT_SECRET = 'your-super-secret-jwt-key-min-32-chars';
const BASE_URL = 'http://localhost:5000/api/v1';

async function testApplyToLandon() {
  try {
    const userRes = await pool.query(`
      SELECT u.id, u.email FROM users u 
      JOIN user_roles ur ON ur.user_id = u.id 
      WHERE ur.role = 'tenant' AND u.is_active = true LIMIT 1;
    `);
    const tenant = userRes.rows[0];

    const token = jwt.sign(
      { userId: tenant.id, email: tenant.email, roles: ['tenant'] },
      JWT_SECRET,
      { expiresIn: '1d' }
    );

    // Landon Property ID
    const landonRes = await pool.query(`SELECT id FROM properties WHERE name = 'Landon' LIMIT 1;`);
    const landonId = landonRes.rows[0].id;

    console.log("Applying to Landon (without unitId)...");
    const res = await fetch(`${BASE_URL}/applications/draft`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        propertyId: landonId,
        step: 5,
        personalInfo: { fullName: 'Test Tenant', email: tenant.email }
      })
    });

    const data = await res.json();
    console.log("Application Draft Response:", data);

  } catch (err) {
    console.error("Test Error:", err);
  } finally {
    pool.end();
  }
}
testApplyToLandon();
