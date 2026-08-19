const jwt = require('jsonwebtoken');

const JWT_SECRET = 'your-super-secret-jwt-key-min-32-chars';
const BASE_URL = 'http://localhost:5000/api/v1';

// Mock tenant user token
const tenantToken = jwt.sign(
  { id: '024ea084-0f23-4788-b189-7bfcd6bb30e9', email: 'tenant@example.com', roles: ['tenant'] },
  JWT_SECRET,
  { expiresIn: '1d' }
);

async function test() {
  try {
    console.log("1. Testing GET /properties/search ...");
    const searchRes = await fetch(`${BASE_URL}/properties/search?page=1&limit=50`);
    const searchData = await searchRes.json();
    console.log(`✅ Success! Returned ${searchData.data.length} properties.`);
    const titles = searchData.data.map(p => p.title || p.name);
    console.log("Sample Properties in feed:", titles.slice(0, 10));
    console.log("Contains 'Landon'?", titles.includes('Landon'));
    console.log("Contains 'sanu'?", titles.includes('sanu'));

    console.log("\n2. Testing Save / Unsave toggle ...");
    const propId = searchData.data[0].id;
    console.log("Testing on property ID:", propId, "Title:", searchData.data[0].title);
    
    const save1Res = await fetch(`${BASE_URL}/properties/${propId}/save`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${tenantToken}`, 'Content-Type': 'application/json' }
    });
    const save1 = await save1Res.json();
    console.log("Save Response (Toggle):", save1);

    const savedListRes = await fetch(`${BASE_URL}/properties/saved/me`, {
      headers: { Authorization: `Bearer ${tenantToken}` }
    });
    const savedList = await savedListRes.json();
    console.log(`Saved List count: ${savedList.data.length}`);
    if (savedList.data.length > 0) {
      console.log("First Saved item:", savedList.data[0]?.title, "Rent:", savedList.data[0]?.rent_amount, "Location:", savedList.data[0]?.location);
    }

    console.log("\n3. Testing Delete endpoint ...");
    const deleteRes = await fetch(`${BASE_URL}/properties/${propId}/save`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${tenantToken}` }
    });
    const deleteData = await deleteRes.json();
    console.log("Delete Response:", deleteData);

    const savedListAfterRes = await fetch(`${BASE_URL}/properties/saved/me`, {
      headers: { Authorization: `Bearer ${tenantToken}` }
    });
    const savedListAfter = await savedListAfterRes.json();
    console.log(`Saved List count after delete: ${savedListAfter.data.length}`);

  } catch (err) {
    console.error("Test Error:", err);
  }
}
test();
