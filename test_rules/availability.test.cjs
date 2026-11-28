// Etapa B: structured availability (teachers.availabilitySlots) and compatibility
// with profiles created before it existed.
const { readFileSync } = require('node:fs');
const { test, before, beforeEach, after } = require('node:test');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, updateDoc, writeBatch, serverTimestamp, deleteField } = require('firebase/firestore');
const { user, teacher } = require('./fixtures.cjs');

let env;
before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-pertoprof',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') } });
});
beforeEach(async () => env.clearFirestore());
after(async () => { if (env) await env.cleanup(); });

const db = (uid = 'alice', verified = true) => env.authenticatedContext(uid,
  { email: `${uid}@example.com`, email_verified: verified }).firestore();
const slot = (weekday, startMinute, endMinute) => ({ weekday, startMinute, endMinute });

function createTeacher(data) {
  const store = db('alice');
  const batch = writeBatch(store);
  batch.set(doc(store, 'users/alice'), user('teacher', 'alice', { city: data.city, state: data.state }));
  batch.set(doc(store, 'teachers/alice'), data);
  return batch.commit();
}

test('legacy profile without slots keeps working (create, read and update)', async () => {
  await assertSucceeds(createTeacher(teacher('alice')));
  await assertSucceeds(getDoc(doc(db('bob'), 'teachers/alice')));
  await assertSucceeds(updateDoc(doc(db('alice'), 'teachers/alice'), { bio:
    'Aulas de matemática com exercícios práticos e revisão semanal.', updatedAt: serverTimestamp() }));
});

test('worst case (10 subjects + 20 slots) fits the rules expression budget', async () => {
  const subjects = ['Matemática', 'Física', 'Química', 'Biologia', 'Português', 'Redação',
    'Inglês', 'Espanhol', 'História', 'Geografia'];
  const slots = Array.from({ length: 20 }, (_, i) => slot((i % 7) + 1, 360 + i * 30, 420 + i * 30));
  await assertSucceeds(createTeacher(teacher('alice', { subjects, availabilitySlots: slots })));
  await assertSucceeds(updateDoc(doc(db('alice'), 'teachers/alice'), {
    availabilitySlots: slots.slice().reverse(), updatedAt: serverTimestamp() }));
});

test('owner adds, edits and removes slots; others cannot', async () => {
  await createTeacher(teacher('alice'));
  const ref = doc(db('alice'), 'teachers/alice');
  await assertSucceeds(updateDoc(ref, { availabilitySlots: [slot(1, 480, 720)], updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref, { availabilitySlots: [slot(1, 480, 720), slot(2, 840, 1080)],
    updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref, { availabilitySlots: [], updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref, { availabilitySlots: deleteField(), updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(db('bob'), 'teachers/alice'), {
    availabilitySlots: [slot(1, 480, 720)], updatedAt: serverTimestamp() }));
});

// Per-slot content is validated by the app (budget limit, see firestore.rules);
// the rules guarantee the field is a bounded list.
test('availabilitySlots must be a list of at most 20 entries', async () => {
  await createTeacher(teacher('alice'));
  const ref = doc(db('alice'), 'teachers/alice');
  for (const availabilitySlots of ['segunda 8h', 42, { weekday: 1 },
    Array.from({ length: 21 }, () => slot(1, 480, 720))]) {
    await assertFails(updateDoc(ref, { availabilitySlots, updatedAt: serverTimestamp() }));
  }
  await assertFails(updateDoc(ref, { availabilityExtra: [], updatedAt: serverTimestamp() }));
});
