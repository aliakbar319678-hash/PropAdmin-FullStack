import { query } from '../db';

async function main() {
  try {
    console.log('Adding updated_at column to units table...');
    await query(`
      ALTER TABLE units ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE;
    `);
    
    // Optionally update existing rows to current time so they aren't null, though not strictly required.
    await query(`
      UPDATE units SET updated_at = created_at WHERE updated_at IS NULL;
    `);
    
    console.log('Migration successful.');
  } catch (err) {
    console.error('Migration failed:', err);
  }
  process.exit();
}

main();
