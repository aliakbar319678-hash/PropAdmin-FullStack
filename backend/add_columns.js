const { Pool } = require('pg');
require('dotenv').config();
const pool = new Pool({ connectionString: 'postgresql://postgres:postgres@localhost:5432/propadmin' });
pool.query(`
  ALTER TABLE applications 
  ADD COLUMN IF NOT EXISTS current_step INTEGER DEFAULT 1,
  ADD COLUMN IF NOT EXISTS personal_info JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS income_employment JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS references_data JSONB DEFAULT '[]',
  ADD COLUMN IF NOT EXISTS documents JSONB DEFAULT '[]';
`).then(res => {
  console.log("Columns added successfully");
  pool.end();
}).catch(console.error);
