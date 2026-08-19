const { Pool } = require('pg');
require('dotenv').config();

const pool = new Pool({
  user: process.env.DB_USER || 'postgres',
  host: process.env.DB_HOST || 'localhost',
  database: process.env.DB_NAME || 'propadmin',
  password: process.env.DB_PASSWORD || 'admin',
  port: process.env.DB_PORT || 5432,
});

async function fix() {
  try {
    await pool.query('ALTER TABLE applications ADD COLUMN IF NOT EXISTS screening_provider_ref VARCHAR(255)');
    await pool.query('ALTER TABLE applications ADD COLUMN IF NOT EXISTS screening_charge_id VARCHAR(255)');
    console.log('Columns added successfully.');
  } catch (e) {
    console.error(e);
  } finally {
    pool.end();
  }
}
fix();
