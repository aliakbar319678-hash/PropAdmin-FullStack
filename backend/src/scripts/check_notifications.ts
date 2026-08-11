import { query } from '../db';

async function main() {
    try {
        const res = await query(`SELECT DISTINCT type FROM notifications;`);
        console.log('Existing notification types:', res.rows.map((r: any) => r.type));
    } catch (err) {
        console.error(err);
    }
}
main().catch(console.error).finally(() => process.exit(0));
