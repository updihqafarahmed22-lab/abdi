import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

const uid = process.argv[2];
if (!uid) {
  throw new Error('Usage: npm run set-admin -- FIREBASE_AUTH_UID');
}

const projectId = process.env.GOOGLE_CLOUD_PROJECT;
if (!projectId) {
  throw new Error('Set GOOGLE_CLOUD_PROJECT to your Firebase project ID.');
}

const app = initializeApp({
  credential: applicationDefault(),
  projectId,
});
const auth = getAuth(app);
const user = await auth.getUser(uid);

await auth.setCustomUserClaims(uid, {
  ...user.customClaims,
  admin: true,
});

console.log(`Granted admin claim to ${user.email ?? user.uid} (${user.uid}).`);
