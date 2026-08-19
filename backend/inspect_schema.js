const { Pool } = require('pg');
const pool = new Pool({
  connectionString: process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5432/propadmin',
});

async function inspect() {
  try {
    const pCols = await pool.query(`
      SELECT column_name, data_type 
      FROM information_schema.columns 
      WHERE table_name = 'properties';
    `);
    console.log("PROPERTIES COLUMNS:", pCols.rows.map(r => r.column_name));

    const uCols = await pool.query(`
      SELECT column_name, data_type 
      FROM information_schema.columns 
      WHERE table_name = 'units';
    `);
    console.log("UNITS COLUMNS:", uCols.rows.map(r => r.column_name));
  } catch (e) {
    console.error(e);
  } finally {
    pool.end();
  }
}
inspect();
