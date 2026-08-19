const { query } = require('../src/db');
async function run() {
  try {
    const res = await query("UPDATE applications SET submitted_at = NOW() WHERE submitted_at IS NULL AND current_step = 5;");
    console.log('Updated ' + res.rowCount + ' applications');
    process.exit(0);
  } catch(e) {
    console.error(e);
    process.exit(1);
  }
}
run();
