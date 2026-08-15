const { Client } = require('pg');
async function test() {
  const passwords = ['postgres', 'password', '1234', '123456', 'admin', 'root', ''];
  for (const p of passwords) {
    const client = new Client({
      user: 'postgres',
      host: 'localhost',
      database: 'postgres',
      password: p,
      port: 5432,
    });
    try {
      await client.connect();
      console.log('SUCCESS: ' + p);
      await client.end();
      process.exit(0);
    } catch (e) {
      // ignore
    }
  }
  console.log('FAILED');
}
test();
