// Qualidade de vida: indicador de leitura do chat e confirmação de presença.
const { readFileSync } = require('node:fs');
const { test, before, beforeEach, after } = require('node:test');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, updateDoc, serverTimestamp, Timestamp } = require('firebase/firestore');

let env;
before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-pertoprof',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') } });
});
after(async () => { if (env) await env.cleanup(); });
const at = (hours) => Timestamp.fromMillis(Date.now() + hours * 3600e3);

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const s = ctx.firestore();
    await setDoc(doc(s, 'contracts/c1'), { studentId: 'ana', teacherId: 'tina', status: 'accepted',
      studentSnapshot: { name: 'Ana Silva', city: 'Salvador', state: 'BA', bio: '', interests: [], goals: '' },
      teacherSnapshot: { publicName: 'Tina Costa', city: 'Salvador', state: 'BA' }, message: '',
      endRequestedBy: null, createdAt: Timestamp.now(), updatedAt: Timestamp.now() });
    const lesson = (start) => ({ studentId: 'ana', teacherId: 'tina', proposedBy: 'tina',
      startAt: at(start), endAt: at(start + 1), meetingUrl: null, note: '', status: 'accepted',
      version: 1, responseNote: null, createdAt: Timestamp.now(), updatedAt: Timestamp.now() });
    await setDoc(doc(s, 'contracts/c1/proposals/futura'), lesson(24));
    await setDoc(doc(s, 'contracts/c1/proposals/passada'), lesson(-5));
  });
});

const db = (uid) => env.authenticatedContext(uid, { email: `${uid}@example.com`, email_verified: true }).firestore();

test('leitura do chat: cada parte marca só o próprio horário, com hora do servidor', async () => {
  const mark = (uid, data) => updateDoc(doc(db(uid), 'contracts/c1'), data);
  await assertSucceeds(mark('ana', { studentReadAt: serverTimestamp() }));
  await assertSucceeds(mark('tina', { teacherReadAt: serverTimestamp() }));
  await assertFails(mark('ana', { teacherReadAt: serverTimestamp() }));
  await assertFails(mark('ana', { studentReadAt: Timestamp.fromMillis(0) }));
  await assertFails(mark('bruno', { studentReadAt: serverTimestamp() }));
  // Junto com outra alteração: negado.
  await assertFails(mark('ana', { studentReadAt: serverTimestamp(), message: 'x' }));
  // A outra parte lê o estado pelo documento da contratação.
  const c = (await getDoc(doc(db('tina'), 'contracts/c1'))).data();
  if (!c.studentReadAt) throw new Error('marcador não gravado');
});

test('presença: cada parte confirma a própria, até o fim da aula', async () => {
  const confirm = (uid, id, data) => updateDoc(doc(db(uid), `contracts/c1/proposals/${id}`),
    { updatedAt: serverTimestamp(), ...data });
  await assertSucceeds(confirm('ana', 'futura', { studentConfirmedAt: serverTimestamp() }));
  await assertSucceeds(confirm('tina', 'futura', { teacherConfirmedAt: serverTimestamp() }));
  await assertFails(confirm('ana', 'futura', { teacherConfirmedAt: serverTimestamp() }));
  await assertFails(confirm('bruno', 'futura', { studentConfirmedAt: serverTimestamp() }));
  await assertFails(confirm('ana', 'passada', { studentConfirmedAt: serverTimestamp() }));
  await assertFails(confirm('ana', 'futura', { studentConfirmedAt: Timestamp.fromMillis(0) }));
  // Confirmar não altera a situação da aula.
  await assertFails(confirm('ana', 'futura', { studentConfirmedAt: serverTimestamp(), status: 'cancelled' }));
});
