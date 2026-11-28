const { readFileSync } = require('node:fs');
const { test, before, beforeEach, after } = require('node:test');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, getDocs, updateDoc, deleteDoc, collection, query, limit, where,
  writeBatch, serverTimestamp, Timestamp, deleteField } = require('firebase/firestore');
let env;
before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-pertoprof',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') } });
});
beforeEach(async () => env.clearFirestore());
after(async () => { if (env) await env.cleanup(); });
const { user, teacher, searchFields } = require('./fixtures.cjs');
const db = (uid = 'alice', verified = true) => env.authenticatedContext(uid,
  { email: `${uid}@example.com`, email_verified: verified }).firestore();
async function createTeacher(store = db(), change = {}) {
  const batch = writeBatch(store);
  batch.set(doc(store, 'users/alice'), user('teacher'));
  batch.set(doc(store, 'teachers/alice'), { ...teacher(), ...change });
  return batch.commit();
}
test('student creates own private profile, including before email verification', async () => {
  const store = db('alice', false);
  await assertSucceeds(setDoc(doc(store, 'users/alice'), user()));
  await assertSucceeds(getDoc(doc(store, 'users/alice')));
});
test('teacher creation is atomic and permitted before verification', async () => {
  await assertSucceeds(createTeacher(db('alice', false)));
});
test('teacher cannot create only the users document', async () => {
  await assertFails(setDoc(doc(db(), 'users/alice'), user('teacher')));
});
test('teacher cannot create orphan professional document or impersonate UID', async () => {
  await assertFails(setDoc(doc(db(), 'teachers/alice'), teacher()));
  await assertFails(setDoc(doc(db(), 'users/bob'), user('student', 'bob')));
  await assertFails(setDoc(doc(db(), 'users/alice'), { ...user(), uid: 'bob' }));
});
test('private data cannot be read by strangers or queried as a collection', async () => {
  await setDoc(doc(db(), 'users/alice'), user());
  await assertFails(getDoc(doc(db('bob'), 'users/alice')));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'users/alice')));
  await assertFails(getDocs(query(collection(db(), 'users'), limit(10))));
});
test('unauthenticated clients have no database access', async () => {
  const store = env.unauthenticatedContext().firestore();
  await assertFails(setDoc(doc(store, 'users/alice'), user()));
  await assertFails(getDocs(query(collection(store, 'teachers'), limit(10))));
});
test('only professional data is readable by verified members', async () => {
  await createTeacher();
  await assertSucceeds(getDoc(doc(db('bob'), 'teachers/alice')));
  const active = where('active', '==', true);
  await assertSucceeds(getDocs(query(collection(db('bob'), 'teachers'), active, limit(50))));
  await assertFails(getDocs(query(collection(db('bob'), 'teachers'), limit(50))));
  await assertFails(getDoc(doc(db('bob', false), 'teachers/alice')));
  await assertFails(getDocs(query(collection(db('bob'), 'teachers'), active)));
  await assertFails(getDocs(query(collection(db('bob'), 'teachers'), active, limit(51))));
});
test('owner may edit valid private fields; another member cannot', async () => {
  await setDoc(doc(db(), 'users/alice'), user());
  await assertSucceeds(updateDoc(doc(db(), 'users/alice'), { fullName: 'Ana Souza', updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(db('bob'), 'users/alice'), { fullName: 'Outro Nome', updatedAt: serverTimestamp() }));
});
test('role, UID, email, consent and creation time are immutable', async () => {
  const store = db(); await setDoc(doc(store, 'users/alice'), user());
  for (const patch of [{ role: 'teacher' }, { uid: 'bob' }, { email: 'bob@example.com' },
    { termsVersion: 'other' }, { termsAcceptedAt: Timestamp.fromMillis(0) }, { createdAt: Timestamp.fromMillis(0) }]) {
    await assertFails(updateDoc(doc(store, 'users/alice'), { ...patch, updatedAt: serverTimestamp() }));
  }
});
test('admin role, password fields, extra fields and spoofed emails are rejected', async () => {
  for (const patch of [{ role: 'admin' }, { password: 'secret' }, { extraData: 'attack' }, { email: 'bob@example.com' }]) {
    await assertFails(setDoc(doc(db(), 'users/alice'), { ...user(), ...patch }));
  }
});
test('create and update enforce types, required fields and size limits', async () => {
  await assertFails(setDoc(doc(db(), 'users/alice'), { ...user(), fullName: 42 }));
  await assertFails(setDoc(doc(db(), 'users/alice'), { ...user(), city: 'x'.repeat(101) }));
  await setDoc(doc(db(), 'users/alice'), user());
  for (const patch of [{ fullName: deleteField() }, { fullName: 'x'.repeat(121) }, { city: 42 }, { state: 'XX' }]) {
    await assertFails(updateDoc(doc(db(), 'users/alice'), { ...patch, updatedAt: serverTimestamp() }));
  }
});
test('timestamps cannot be forged by client', async () => {
  await assertFails(setDoc(doc(db(), 'users/alice'), { ...user(), createdAt: Timestamp.fromMillis(0) }));
  await assertFails(setDoc(doc(db(), 'users/alice'), { ...user(), updatedAt: Timestamp.fromMillis(0) }));
});
test('initial ratings, injected email and invalid professional fields are rejected', async () => {
  for (const patch of [{ ratingAverage: 5 }, { ratingCount: 1 }, { email: 'private@example.com' },
    { bio: 'x'.repeat(2001) }, { subjects: [42] }, { subjects: [] }, { subjects: Array(11).fill('Math') },
    { hourlyRate: 0 }, { hourlyRate: -1 }, { hourlyRate: 10001 }, { teachingMode: 'invalid' }]) {
    await assertFails(createTeacher(db(), patch));
  }
});
test('professional update checks schema, ownership and immutable rating stats', async () => {
  await createTeacher();
  await assertSucceeds(updateDoc(doc(db(), 'teachers/alice'), { hourlyRate: 95, updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(db('bob'), 'teachers/alice'), { hourlyRate: 1, updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(db('alice', false), 'teachers/alice'), { hourlyRate: 1, updatedAt: serverTimestamp() }));
  for (const patch of [{ ratingAverage: 5 }, { ratingCount: 1 }, { userId: 'bob' }, { createdAt: Timestamp.fromMillis(0) },
    { email: 'private@example.com' }, { bio: 42 }, { subjects: ['ok', {}] }, { education: deleteField() }, { availability: 'x'.repeat(501) }]) {
    await assertFails(updateDoc(doc(db(), 'teachers/alice'), { ...patch, updatedAt: serverTimestamp() }));
  }
});
test('city and state updates must be atomic across private and professional profiles', async () => {
  const store = db(); await createTeacher(store);
  await assertFails(updateDoc(doc(store, 'users/alice'), { city: 'Recife', updatedAt: serverTimestamp() }));
  const batch = writeBatch(store);
  batch.update(doc(store, 'users/alice'), { city: 'Recife', state: 'PE', updatedAt: serverTimestamp() });
  batch.update(doc(store, 'teachers/alice'), { city: 'Recife', state: 'PE', updatedAt: serverTimestamp(),
    ...searchFields({ ...teacher(), city: 'Recife', state: 'PE' }) });
  await assertSucceeds(batch.commit());
});
test('deletion, arbitrary paths, subcollections, reviews and bookings denied', async () => {
  const store = db(); await setDoc(doc(store, 'users/alice'), user());
  // Exclusão de conta: só o titular apaga o próprio cadastro (account.test.cjs).
  await assertFails(deleteDoc(doc(db('bob'), 'users/alice')));
  for (const path of ['users/alice/private/secret', 'reviews/1', 'bookings/1', 'admin/settings']) {
    await assertFails(setDoc(doc(store, path), { test: true }));
    await assertFails(getDoc(doc(store, path)));
  }
});
