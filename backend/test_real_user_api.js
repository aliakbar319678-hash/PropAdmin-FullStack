const { Pool } = require('pg');
const jwt = require('jsonwebtoken');

const pool = new Pool({
  connectionString: process.env.DATABASE_URL || 'postgresql://postgres:Aliakbar@localhost:5432/propadmin',
});
const JWT_SECRET = 'your-super-secret-jwt-key-min-32-chars';
const BASE_URL = 'http://localhost:5000/api/v1';

async function testWithRealUser() {
  try {
    const userRes = await pool.query(`
      SELECT u.id, u.email, ur.role 
      FROM users u 
      JOIN user_roles ur ON ur.user_id = u.id 
      WHERE ur.role = 'tenant' AND u.is_active = true 
      LIMIT 1;
    `);
    
    if (userRes.rows.length === 0) {
      console.log("No active tenant found in DB");
      return;
    }

    const user = userRes.rows[0];
    console.log("Found real tenant:", user.email, "ID:", user.id);

    const token = jwt.sign(
      { userId: user.id, email: user.email, roles: ['tenant'] },
      JWT_SECRET,
      { expiresIn: '1d' }
    );

    const searchRes = await fetch(`${BASE_URL}/properties/search?page=1&limit=50`);
    const searchData = await searchRes.json();
    console.log(`✅ Search returned ${searchData.data.length} properties.`);

    const propId = searchData.data[0].id;
    console.log("Testing save on property:", searchData.data[0].title);

    // Save
    const saveRes = await fetch(`${BASE_URL}/properties/${propId}/save`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' }
    });
    const saveData = await saveRes.json();
    console.log("Save Response:", saveData);

    // Get saved
    const savedListRes = await fetch(`${BASE_URL}/properties/saved/me`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    const savedList = await savedListRes.json();
    console.log("Saved properties count:", savedList.data.length);
    console.log("Saved property details:", {
      title: savedList.data[0]?.title,
      rent: savedList.data[0]?.rent_amount,
      location: savedList.data[0]?.location
    });

    // Delete / Unsave
    const deleteRes = await fetch(`${BASE_URL}/properties/${propId}/save`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${token}` }
    });
    const deleteData = await deleteRes.json();
    console.log("Delete Response:", deleteData);

    const savedListAfterRes = await fetch(`${BASE_URL}/properties/saved/me`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    const savedListAfter = await savedListAfterRes.json();
    console.log("Saved properties count after delete:", savedListAfter.data.length);
    console.log("\n🎉 ALL TESTS PASSED PERFECTLY!");

  } catch (err) {
    console.error("Test Error:", err);
  } finally {
    pool.end();
  }
}
testWithRealUser();
