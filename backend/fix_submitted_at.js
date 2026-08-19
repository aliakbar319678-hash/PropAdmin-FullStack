const { Pool } = require('pg');

const pool = new Pool({
  connectionString: process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5432/propadmin',
});

async function run() {
  try {
    await pool.query(`ALTER TABLE applications ADD COLUMN IF NOT EXISTS submitted_at TIMESTAMP`);
    console.log('Successfully added submitted_at column to applications table');
  } catch (err) {
    console.error('Error:', err);
  } finally {
    pool.end();
  }
}
run();
