import { query } from './src/db';

async function main() {
  try {
    const units = await query(`
      SELECT column_name, data_type 
      FROM information_schema.columns 
      WHERE table_name = 'units';
    `);
    console.log('UNITS TABLE SCHEMA:');
    console.log(units.rows);

    const properties = await query(`
      SELECT column_name, data_type 
      FROM information_schema.columns 
      WHERE table_name = 'properties';
    `);
    console.log('PROPERTIES TABLE SCHEMA:');
    console.log(properties.rows);
  } catch (err) {
    console.error(err);
  }
  process.exit();
}

main();
