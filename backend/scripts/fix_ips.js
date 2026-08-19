const { Client } = require('pg');
require('dotenv').config();

const oldIp = '192.168.1.105';
const newIp = '192.168.1.22';

async function fix() {
  const client = new Client({
    connectionString: process.env.DATABASE_URL
  });
  await client.connect();

  console.log('Fixing avatar_url...');
  await client.query(`UPDATE user_profiles SET avatar_url = REPLACE(avatar_url, $1, $2)`, [oldIp, newIp]);

  console.log('Fixing properties.images...');
  await client.query(`UPDATE properties SET images = (REPLACE(images::text, $1, $2))::jsonb WHERE images::text LIKE $3`, [oldIp, newIp, '%' + oldIp + '%']);

  console.log('Fixing work_orders.photos...');
  await client.query(`UPDATE work_orders SET photos = (REPLACE(photos::text, $1, $2))::jsonb WHERE photos::text LIKE $3`, [oldIp, newIp, '%' + oldIp + '%']);

  console.log('Fixing kyc_documents.file_url...');
  await client.query(`UPDATE kyc_documents SET file_url = REPLACE(file_url, $1, $2)`, [oldIp, newIp]);

  console.log('Done fixing URLs.');
  await client.end();
}

fix().catch(console.error);
