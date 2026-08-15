import { query } from './db';

async function fix() {
  try {
    console.log('Dropping old constraint...');
    await query("ALTER TABLE transactions DROP CONSTRAINT IF EXISTS transactions_type_check");
    
    console.log('Adding new constraint...');
    await query("ALTER TABLE transactions ADD CONSTRAINT transactions_type_check CHECK (type IN ('rent', 'deposit', 'maintenance', 'utility', 'late_fee', 'other', 'setup'))");
    console.log('Done!');
  } catch (err) {
    console.error(err);
  } finally {
    process.exit(0);
  }
}

fix();
