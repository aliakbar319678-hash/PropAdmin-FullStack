const { Pool } = require('pg');

const pool = new Pool({
  host: 'localhost',
  port: 5432,
  database: 'propadmin',
  user: 'postgres',
  password: 'Aliakbar',
});

async function migrate() {
  try {
    await pool.query(`
      CREATE TABLE IF NOT EXISTS saved_cards (
        id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
        user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        role VARCHAR(20) NOT NULL CHECK (role IN ('tenant','landlord','vendor')),
        cardholder_name VARCHAR(100) NOT NULL,
        card_last4 CHAR(4) NOT NULL,
        card_expiry VARCHAR(7) NOT NULL,
        card_type VARCHAR(20) NOT NULL DEFAULT 'Visa',
        created_at TIMESTAMPTZ DEFAULT NOW(),
        updated_at TIMESTAMPTZ DEFAULT NOW(),
        UNIQUE(user_id, role)
      )
    `);
    console.log('saved_cards table created OK');

    await pool.query(`
      CREATE TABLE IF NOT EXISTS payments (
        id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
        user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        role VARCHAR(20) NOT NULL,
        payment_type VARCHAR(50) NOT NULL,
        amount DECIMAL(10,2) NOT NULL,
        status VARCHAR(20) NOT NULL DEFAULT 'paid',
        fake_transaction_id VARCHAR(30) NOT NULL,
        card_last4 CHAR(4),
        description TEXT,
        metadata JSONB DEFAULT '{}',
        created_at TIMESTAMPTZ DEFAULT NOW()
      )
    `);
    console.log('payments table created OK');

    await pool.query(`CREATE INDEX IF NOT EXISTS idx_payments_user_id ON payments(user_id)`);
    await pool.query(`CREATE INDEX IF NOT EXISTS idx_saved_cards_user_id ON saved_cards(user_id)`);
    console.log('Indexes created OK');

    console.log('Migration COMPLETE');
  } catch (e) {
    console.error('Migration FAILED:', e.message);
  } finally {
    await pool.end();
  }
}

migrate();
