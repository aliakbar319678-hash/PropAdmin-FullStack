import { query } from '../db';

async function clean() {
  const dummyEmails = [
    'c.rivera@estate.net',
    'aisha@propmanage.io',
    'james.h@tenant.io',
    'priya.m@landlord.com',
    'tw@vendorpro.com',
    'sam.lee@rents.co'
  ];

  console.log('Finding dummy users to clean:', dummyEmails);

  const usersRes = await query('SELECT id, email FROM users WHERE email = ANY($1)', [dummyEmails]);
  const userIds = usersRes.rows.map(r => r.id);

  if (userIds.length > 0) {
    console.log(`Found ${userIds.length} dummy users:`, userIds);

    // 1. LMS & user specific
    await query('DELETE FROM certificates WHERE user_id = ANY($1)', [userIds]);
    await query('DELETE FROM enrollments WHERE user_id = ANY($1)', [userIds]);
    await query('DELETE FROM discussion_replies WHERE user_id = ANY($1)', [userIds]);
    await query('DELETE FROM discussions WHERE user_id = ANY($1)', [userIds]);
    await query('DELETE FROM notifications WHERE user_id = ANY($1)', [userIds]);
    await query('DELETE FROM user_roles WHERE user_id = ANY($1)', [userIds]);
    await query('DELETE FROM user_profiles WHERE user_id = ANY($1)', [userIds]);

    // 2. Financial / Operations / Property dependencies
    await query('DELETE FROM escrow_ledgers WHERE user_id = ANY($1)', [userIds]);
    try { await query('DELETE FROM escrow_ledgers WHERE property_id IN (SELECT id FROM properties WHERE landlord_id = ANY($1))', [userIds]); } catch (e) {}
    try { await query('DELETE FROM rent_payments WHERE tenant_id = ANY($1)', [userIds]); } catch (e) {}
    try { await query('DELETE FROM leases WHERE tenant_id = ANY($1) OR landlord_id = ANY($1)', [userIds]); } catch (e) {}
    try { await query('DELETE FROM applications WHERE tenant_id = ANY($1) OR landlord_id = ANY($1)', [userIds]); } catch (e) {}
    try { await query('DELETE FROM maintenance_tickets WHERE tenant_id = ANY($1)', [userIds]); } catch (e) {}
    try { await query('DELETE FROM work_orders WHERE tenant_id = ANY($1) OR landlord_id = ANY($1) OR assigned_vendor_id = ANY($1)', [userIds]); } catch (e) {}

    // Delete units of properties owned by dummy landlords
    try { await query('DELETE FROM units WHERE property_id IN (SELECT id FROM properties WHERE landlord_id = ANY($1))', [userIds]); } catch (e) {}
    
    // Explicitly delete properties owned by dummy landlords
    try { await query('DELETE FROM properties WHERE landlord_id = ANY($1) OR manager_id = ANY($1)', [userIds]); } catch (e) {}

    // Now delete from users table
    const deleteUsersRes = await query('DELETE FROM users WHERE id = ANY($1)', [userIds]);
    console.log(`Successfully purged ${deleteUsersRes.rowCount ?? 0} dummy user records from users table.`);
  } else {
    console.log('No dummy students found to delete.');
  }
  process.exit(0);
}

clean().catch(err => {
  console.error('Error during cleanup:', err);
  process.exit(1);
});
