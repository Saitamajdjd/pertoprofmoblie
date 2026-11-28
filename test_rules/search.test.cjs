// Etapa A: search fields validation and the exact query shapes built by
// lib/features/search/data/teacher_search_repository.dart.
const { readFileSync } = require('node:fs');
const assert = require('node:assert/strict');
const { test, before, beforeEach, after } = require('node:test');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDocs, updateDoc, collection, query, where, orderBy, limit, startAfter,
  writeBatch, serverTimestamp } = require('firebase/firestore');
const { user, teacher, searchFields, normalizeKey } = require('./fixtures.cjs');

let env;
before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-pertoprof',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') } });
});
beforeEach(async () => env.clearFirestore());
after(async () => { if (env) await env.cleanup(); });

const db = (uid = 'alice', verified = true) => env.authenticatedContext(uid,
  { email: `${uid}@example.com`, email_verified: verified }).firestore();

async function createTeacher(uid, change = {}, raw = null) {
  const store = db(uid);
  const data = raw ?? teacher(uid, change);
  const batch = writeBatch(store);
  batch.set(doc(store, `users/${uid}`), user('teacher', uid, { city: data.city, state: data.state }));
  batch.set(doc(store, `teachers/${uid}`), data);
  return batch.commit();
}

async function seed(uid, change) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), `teachers/${uid}`), teacher(uid, change));
  });
}

test('normalization in rules matches the app for accents, case and spaces', async () => {
  await assertSucceeds(createTeacher('alice', { city: 'SÃO  JOÃO DEL-REI', state: 'MG',
    subjects: ['Inglês', 'Física Básica', 'Redação'] }));
  assert.equal(normalizeKey('  SÃO  JOÃO DEL-REI '), 'sao joao del-rei');
});

test('ten subjects stay within the rules expression budget', async () => {
  const subjects = ['Matemática', 'Física', 'Química', 'Biologia', 'Português', 'Redação',
    'Inglês', 'Espanhol', 'História', 'Geografia'];
  await assertSucceeds(createTeacher('alice', { subjects, city: 'Ribeirão Preto', state: 'SP' }));
  await assertSucceeds(updateDoc(doc(db('alice'), 'teachers/alice'), { updatedAt: serverTimestamp(),
    ...searchFields({ ...teacher('alice', { subjects, city: 'Ribeirão Preto', state: 'SP' }), hourlyRate: 80.5 }) }));
});

test('forged or inconsistent search fields are rejected', async () => {
  const valid = teacher('alice');
  const forged = [
    { cityNorm: 'rio de janeiro' },
    { cityNorm: 'Salvador' },
    { cityNorm: 42 },
    { searchKeys: [...valid.searchKeys, 'uf:RJ|*'] },
    { searchKeys: [...valid.searchKeys, 'cidade:SP:sao paulo|matematica', 'br|x', 'uf:SP|x'] },
    { searchKeys: ['br|*', 'uf:RJ|*', 'cidade:BA:salvador|*', ...valid.searchKeys.slice(3)] },
    { searchKeys: valid.searchKeys.map((k) => k.replace('salvador', 'recife00')) },
    { searchKeys: valid.searchKeys.slice(0, 3) },
    { searchKeys: [...valid.searchKeys.slice(3), ...valid.searchKeys.slice(0, 3)] },
    { priceBand: 'ate50' },
    { active: 'yes' },
  ];
  for (const patch of forged) {
    await assertFails(createTeacher('alice', {}, { ...valid, ...patch }));
  }
  const missing = { ...valid };
  delete missing.searchKeys;
  await assertFails(createTeacher('alice', {}, missing));
  await assertSucceeds(createTeacher('alice', {}, valid));
});

test('price bands follow the hourly rate boundaries', async () => {
  for (const [rate, band] of [[50, 'ate50'], [50.01, '50a100'], [100, '50a100'], [150, '100a150'],
    [250, '150a250'], [250.5, 'acima250']]) {
    await env.clearFirestore();
    const data = teacher('alice', { hourlyRate: rate });
    assert.equal(data.priceBand, band);
    await assertSucceeds(createTeacher('alice', {}, data));
  }
});

test('updating the subject or price requires recomputed search fields', async () => {
  await createTeacher('alice');
  const ref = doc(db('alice'), 'teachers/alice');
  const two = ['Química', 'Física'];
  await assertFails(updateDoc(ref, { subjects: two, updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref, { subjects: two, updatedAt: serverTimestamp(),
    ...searchFields({ ...teacher('alice'), subjects: two }) }));
  await assertFails(updateDoc(ref, { hourlyRate: 300, updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref, { city: 'Recife', state: 'PE', updatedAt: serverTimestamp() }));
});

test('legacy profiles without search fields can be migrated by the owner only', async () => {
  const legacy = teacher('alice');
  for (const key of ['active', 'cityNorm', 'searchKeys', 'priceBand']) delete legacy[key];
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'users/alice'), user('teacher'));
    await setDoc(doc(ctx.firestore(), 'teachers/alice'), legacy);
  });
  const fields = searchFields(teacher('alice'));
  await assertFails(updateDoc(doc(db('alice'), 'teachers/alice'), { hourlyRate: 90, updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(db('bob'), 'teachers/alice'), { ...fields, updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(doc(db('alice'), 'teachers/alice'), { ...fields, updatedAt: serverTimestamp() }));
});

test('owner can pause the profile and paused profiles are excluded from listings', async () => {
  await createTeacher('alice');
  await seed('carla', {});
  await assertSucceeds(updateDoc(doc(db('alice'), 'teachers/alice'), { active: false, updatedAt: serverTimestamp() }));
  const result = await assertSucceeds(getDocs(query(collection(db('bob'), 'teachers'),
    where('active', '==', true), limit(50))));
  assert.deepEqual(result.docs.map((d) => d.id), ['carla']);
  await assertFails(getDocs(query(collection(db('bob'), 'teachers'), where('active', '==', false), limit(50))));
});

test('app query: city + subject ordered by rating', async () => {
  await seed('t1', { subjects: ['Matemática'], ratingAverage: 4.2, ratingCount: 3 });
  await seed('t2', { subjects: ['Matemática', 'Física'], ratingAverage: 4.9, ratingCount: 8 });
  await seed('t3', { subjects: ['Física'], ratingAverage: 5, ratingCount: 1 });
  await seed('t4', { subjects: ['Matemática'], city: 'Feira de Santana', ratingAverage: 5, ratingCount: 2 });
  await seed('t5', { subjects: ['Matemática'], active: false, ratingAverage: 5, ratingCount: 9 });
  const q = query(collection(db('bob'), 'teachers'), where('active', '==', true),
    where('searchKeys', 'array-contains', `cidade:BA:salvador|${normalizeKey('MATEMÁTICA')}`),
    orderBy('ratingAverage', 'desc'), limit(20));
  const result = await assertSucceeds(getDocs(q));
  assert.deepEqual(result.docs.map((d) => d.id), ['t2', 't1']);
});

test('app query: state + modality + price bands ordered by price', async () => {
  await seed('a', { teachingMode: 'online', hourlyRate: 120 });
  await seed('b', { teachingMode: 'both', hourlyRate: 45 });
  await seed('c', { teachingMode: 'inPerson', hourlyRate: 40 });
  await seed('d', { teachingMode: 'online', hourlyRate: 300 });
  await seed('e', { teachingMode: 'online', hourlyRate: 60, city: 'Recife', state: 'PE' });
  const q = query(collection(db('bob'), 'teachers'), where('active', '==', true),
    where('searchKeys', 'array-contains', 'uf:BA|*'),
    where('teachingMode', 'in', ['online', 'both']),
    where('priceBand', 'in', ['ate50', '50a100', '100a150']),
    orderBy('hourlyRate', 'asc'), limit(20));
  const result = await assertSucceeds(getDocs(q));
  assert.deepEqual(result.docs.map((d) => d.id), ['b', 'a']);
});

test('app query: nationwide pagination with startAfter, price descending', async () => {
  for (let i = 1; i <= 5; i++) await seed(`p${i}`, { hourlyRate: i * 20, state: i % 2 ? 'BA' : 'SP', city: 'Centro' });
  const base = [collection(db('bob'), 'teachers'), where('active', '==', true),
    where('searchKeys', 'array-contains', 'br|matematica'), orderBy('hourlyRate', 'desc')];
  const first = await assertSucceeds(getDocs(query(...base, limit(2))));
  assert.deepEqual(first.docs.map((d) => d.id), ['p5', 'p4']);
  const second = await assertSucceeds(getDocs(query(...base, startAfter(first.docs.at(-1)), limit(2))));
  assert.deepEqual(second.docs.map((d) => d.id), ['p3', 'p2']);
  const third = await assertSucceeds(getDocs(query(...base, startAfter(second.docs.at(-1)), limit(2))));
  assert.deepEqual(third.docs.map((d) => d.id), ['p1']);
});

test('unverified members cannot search', async () => {
  await seed('t1', {});
  await assertFails(getDocs(query(collection(db('bob', false), 'teachers'), where('active', '==', true),
    where('searchKeys', 'array-contains', 'br|*'), limit(20))));
});
