const { Pool } = require('pg');
const pool = new Pool({ connectionString: 'postgresql://postgres:postgres@localhost:5432/propadmin' });
pool.query("SELECT column_name, data_type FROM information_schema.columns WHERE table_name = 'applications'").then(res => {
  console.log(JSON.stringify(res.rows, null, 2));
  pool.end();
}).catch(console.error);
