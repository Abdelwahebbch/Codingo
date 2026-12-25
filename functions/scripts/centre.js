// Lists, approves and suspends training centres, and gives one a new admin. Only for the owner of the
// Firebase project: it uses your Google credentials, not a Codingo account.
//   gcloud auth application-default login
//   node functions/scripts/centre.js --project <id> list
//   node functions/scripts/centre.js --project <id> approve <centreId>
//   node functions/scripts/centre.js --project <id> suspend <centreId>
//   node functions/scripts/centre.js --project <id> promote <centreId> <uid>
// With the emulators, set FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 first.
import { parseArgs } from 'node:util';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const { values, positionals: [action, id, uid] } = parseArgs({
  allowPositionals: true, options: { project: { type: 'string' } },
});
const STATUS = { approve: 'approved', suspend: 'suspended' };
const isId = (value) => /^\w+$/.test(value ?? '');
if (!values.project || !(action === 'list' || (STATUS[action] && isId(id))
  || (action === 'promote' && isId(id) && isId(uid)))) {
  console.error('Usage: node functions/scripts/centre.js --project <id> list | approve <centreId> | suspend <centreId> | promote <centreId> <uid>');
  process.exit(1);
}

initializeApp({ projectId: values.project });
const db = getFirestore();
console.log(`Project ${values.project}${process.env.FIRESTORE_EMULATOR_HOST ? ' (emulator)' : ''}`);

if (action === 'list') {
  for (const centre of (await db.collection('centres').get()).docs) {
    const members = (await db.collection('centre_members').where('centreId', '==', centre.id).get()).docs;
    const admins = members.filter((doc) => doc.get('role') === 'admin').map((doc) => doc.get('name'));
    console.log([centre.get('status').padEnd(9), centre.id, `${centre.get('name')}, ${centre.get('city')}`,
      admins.length > 0 ? `admins: ${admins.join(', ')}` : 'NO ADMIN'].join('  '));
    if (admins.length === 0) members.forEach((doc) => console.log(`    ${doc.get('uid')}  ${doc.get('name')}`));
  }
} else if (action === 'promote') {
  const ref = db.doc(`centre_members/${id}_${uid}`);
  const member = await ref.get();
  if (!member.exists) {
    console.error(`${uid} is not in the centre ${id}`);
    process.exit(1);
  }
  await ref.update({ role: 'admin' });
  console.log(`${member.get('name')} is now an admin of ${id}`);
} else {
  const ref = db.doc(`centres/${id}`);
  const centre = await ref.get();
  if (!centre.exists) {
    console.error(`No centre ${id}`);
    process.exit(1);
  }
  await ref.update({ status: STATUS[action] });
  console.log(`${centre.get('name')}: ${centre.get('status')} -> ${STATUS[action]}`);
}
