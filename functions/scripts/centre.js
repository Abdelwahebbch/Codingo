// Lists, approves and suspends training centres. Only for the owner of the
// Firebase project: it uses your Google credentials, not a Codingo account.
//   gcloud auth application-default login
//   node functions/scripts/centre.js --project <id> list
//   node functions/scripts/centre.js --project <id> approve <centreId>
//   node functions/scripts/centre.js --project <id> suspend <centreId>
// With the emulators, set FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 first.
import { parseArgs } from 'node:util';
import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const { values, positionals: [action, id] } = parseArgs({
  allowPositionals: true, options: { project: { type: 'string' } },
});
const STATUS = { approve: 'approved', suspend: 'suspended' };
if (!values.project || (action !== 'list' && !(STATUS[action] && /^\w+$/.test(id ?? '')))) {
  console.error('Usage: node functions/scripts/centre.js --project <id> list | approve <centreId> | suspend <centreId>');
  process.exit(1);
}

initializeApp({ projectId: values.project });
const db = getFirestore();
console.log(`Project ${values.project}${process.env.FIRESTORE_EMULATOR_HOST ? ' (emulator)' : ''}`);

if (action === 'list') {
  for (const centre of (await db.collection('centres').get()).docs) {
    const admins = await db.collection('centre_members')
      .where('centreId', '==', centre.id).where('role', '==', 'admin').get();
    console.log([centre.get('status').padEnd(9), centre.id, `${centre.get('name')}, ${centre.get('city')}`,
      `admins: ${admins.docs.map((doc) => doc.get('name')).join(', ') || 'none'}`].join('  '));
  }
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
