// Aulas: modalidade, cancelamento com autor e data, agenda (collection group)
// e remoção do antigo registro da Google Agenda.
const { readFileSync } = require('node:fs');
const { test, before, beforeEach, after } = require('node:test');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, getDocs, updateDoc, collection, collectionGroup, query, where,
  orderBy, limit, serverTimestamp, Timestamp, writeBatch } = require('firebase/firestore');

let env;
before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-pertoprof',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') } });
});
const at = (hours) => Timestamp.fromMillis(Date.now() + hours * 3600e3);
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const s = ctx.firestore();
    await setDoc(doc(s, 'contracts/c1'), { studentId: 'ana', teacherId: 'tina', status: 'accepted',
      studentSnapshot: { name: 'Ana Silva', city: 'Salvador', state: 'BA', bio: '', interests: [], goals: '' },
      teacherSnapshot: { publicName: 'Tina Costa', city: 'Salvador', state: 'BA' }, message: '',
      endRequestedBy: null, createdAt: Timestamp.now(), updatedAt: Timestamp.now() });
    const lesson = (startHours, extra = {}) => ({ studentId: 'ana', teacherId: 'tina', proposedBy: 'tina',
      startAt: at(startHours), endAt: at(startHours + 1), meetingUrl: null, note: '',
      status: 'accepted', version: 1, responseNote: null, createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(), ...extra });
    await setDoc(doc(s, 'contracts/c1/proposals/futura'), lesson(48, { mode: 'online' }));
    await setDoc(doc(s, 'contracts/c1/proposals/passada'), lesson(-3));
    await setDoc(doc(s, 'contracts/c1/proposals/pendente'), lesson(24, { status: 'pending', proposedBy: 'ana' }));
  });
});
after(async () => { if (env) await env.cleanup(); });

const db = (uid) => env.authenticatedContext(uid, { email: `${uid}@example.com`, email_verified: true }).firestore();
const cancel = (uid, id, extra = {}) => updateDoc(doc(db(uid), `contracts/c1/proposals/${id}`), {
  status: 'cancelled', responseNote: 'Imprevisto', cancelledBy: uid, cancelledAt: serverTimestamp(),
  updatedAt: serverTimestamp(), ...extra });

test('cancelamento registra quem cancelou e quando; aula passada e terceiros não', async () => {
  await assertFails(cancel('bruno', 'futura'));
  await assertFails(cancel('ana', 'passada'));
  // Sem autor/data, autor falso ou data do aparelho: negado.
  await assertFails(updateDoc(doc(db('ana'), 'contracts/c1/proposals/futura'),
    { status: 'cancelled', responseNote: '', updatedAt: serverTimestamp() }));
  await assertFails(cancel('ana', 'futura', { cancelledBy: 'tina' }));
  await assertFails(cancel('ana', 'futura', { cancelledAt: Timestamp.now() }));
  await assertSucceeds(cancel('ana', 'futura', { responseNote: '' })); // motivo opcional
  // Registro preservado: nunca apagado, e não volta a ser confirmado.
  const kept = await getDoc(doc(db('tina'), 'contracts/c1/proposals/futura'));
  if (kept.data().status !== 'cancelled' || kept.data().cancelledBy !== 'ana') throw new Error('registro');
  await assertFails(updateDoc(doc(db('tina'), 'contracts/c1/proposals/futura'),
    { status: 'accepted', updatedAt: serverTimestamp() }));
  await assertSucceeds(setDoc(doc(collection(db('ana'), 'users/tina/notifications')), {
    type: 'proposalCancelled', actorId: 'ana', actorName: 'Ana Silva', contractId: 'c1',
    proposalId: 'futura', read: false, createdAt: serverTimestamp() }));
});

test('professora também cancela', async () => {
  await assertSucceeds(cancel('tina', 'futura'));
});

test('modalidade: online ou presencial; outros valores negados', async () => {
  const proposal = (mode) => ({ studentId: 'ana', teacherId: 'tina', proposedBy: 'tina',
    startAt: at(30), endAt: at(31), meetingUrl: null, note: '', status: 'pending', version: 1,
    responseNote: null, createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    ...(mode === undefined ? {} : { mode }) });
  await assertSucceeds(setDoc(doc(db('tina'), 'contracts/c1/proposals/p1'), proposal('inPerson')));
  await assertSucceeds(setDoc(doc(db('tina'), 'contracts/c1/proposals/p2'), proposal('online')));
  await assertSucceeds(setDoc(doc(db('tina'), 'contracts/c1/proposals/p3'), proposal(undefined)));
  await assertFails(setDoc(doc(db('tina'), 'contracts/c1/proposals/p4'), proposal('both')));
  await assertFails(setDoc(doc(db('tina'), 'contracts/c1/proposals/p5'), proposal(1)));
  // Ao editar a própria proposta, a modalidade pode mudar (valores válidos).
  const edit = (mode) => updateDoc(doc(db('ana'), 'contracts/c1/proposals/pendente'), {
    startAt: at(26), endAt: at(27), mode, version: 2, status: 'pending', responseNote: null,
    updatedAt: serverTimestamp() });
  await assertFails(edit('ambos'));
  await assertSucceeds(edit('inPerson'));
});

test('agenda: janela em tempo real e histórico paginado só do próprio usuário', async () => {
  const since = at(-12);
  await assertSucceeds(getDocs(query(collectionGroup(db('ana'), 'proposals'),
    where('studentId', '==', 'ana'), where('startAt', '>=', since), orderBy('startAt'), limit(200))));
  await assertSucceeds(getDocs(query(collectionGroup(db('tina'), 'proposals'),
    where('teacherId', '==', 'tina'), where('startAt', '<', since), orderBy('startAt', 'desc'),
    limit(50))));
  await assertFails(getDocs(query(collectionGroup(db('bruno'), 'proposals'),
    where('teacherId', '==', 'tina'), where('startAt', '<', since), orderBy('startAt', 'desc'))));
  await assertSucceeds(getDocs(query(collectionGroup(db('ana'), 'proposals'),
    where('studentId', '==', 'ana'), orderBy('startAt', 'desc'), limit(200))));
  await assertSucceeds(getDocs(query(collectionGroup(db('tina'), 'proposals'),
    where('teacherId', '==', 'tina'), orderBy('startAt', 'desc'), limit(200))));
  await assertFails(getDocs(query(collectionGroup(db('bruno'), 'proposals'),
    where('studentId', '==', 'ana'), orderBy('startAt', 'desc'))));
});

// Contratação com aulas futura e passada (estado, pedido de encerramento).
async function seedContract(id, status, endRequestedBy) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const s = ctx.firestore();
    await setDoc(doc(s, `contracts/${id}`), { studentId: 'ana', teacherId: 'tina', status,
      studentSnapshot: { name: 'Ana Silva', city: 'Salvador', state: 'BA', bio: '', interests: [], goals: '' },
      teacherSnapshot: { publicName: 'Tina Costa', city: 'Salvador', state: 'BA' }, message: '',
      endRequestedBy, createdAt: Timestamp.now(), updatedAt: Timestamp.now() });
    if (status === 'accepted') {
      await setDoc(doc(s, 'contractLocks/ana_tina'), { studentId: 'ana', teacherId: 'tina', contractId: id });
    }
    const lesson = (startHours) => ({ studentId: 'ana', teacherId: 'tina', proposedBy: 'tina',
      startAt: at(startHours), endAt: at(startHours + 1), meetingUrl: 'https://meet.example.com/x',
      note: '', status: 'accepted', version: 1, responseNote: null, createdAt: Timestamp.now(),
      updatedAt: Timestamp.now() });
    await setDoc(doc(s, `contracts/${id}/proposals/futura`), lesson(72));
    await setDoc(doc(s, `contracts/${id}/proposals/passada`), lesson(-5));
  });
}
const cancelIn = (uid, contractId, id) => updateDoc(doc(db(uid), `contracts/${contractId}/proposals/${id}`), {
  status: 'cancelled', responseNote: 'Contratação encerrada.', cancelledBy: uid,
  cancelledAt: serverTimestamp(), updatedAt: serverTimestamp() });

test('encerrar a contratação cancela as aulas futuras no mesmo lote', async () => {
  await seedContract('c2', 'accepted', 'tina');
  const s = db('ana');
  const batch = writeBatch(s);
  batch.update(doc(s, 'contracts/c2'), { status: 'completed', completedAt: serverTimestamp(),
    updatedAt: serverTimestamp() });
  batch.delete(doc(s, 'contractLocks/ana_tina'));
  batch.update(doc(s, 'contracts/c2/proposals/futura'), { status: 'cancelled',
    responseNote: 'Contratação encerrada.', cancelledBy: 'ana', cancelledAt: serverTimestamp(),
    updatedAt: serverTimestamp() });
  const notify = (type, proposalId) => batch.set(doc(collection(s, 'users/tina/notifications')), {
    type, actorId: 'ana', actorName: 'Ana Silva', contractId: 'c2', proposalId, read: false,
    createdAt: serverTimestamp() });
  notify('contractCompleted', null);
  notify('proposalCancelled', 'futura');
  await assertSucceeds(batch.commit());
  // A professora lê a aula cancelada (mesmo documento): some das próximas.
  const lesson = await getDoc(doc(db('tina'), 'contracts/c2/proposals/futura'));
  if (lesson.data().status !== 'cancelled' || lesson.data().cancelledBy !== 'ana') {
    throw new Error('aula não cancelada para a professora');
  }
});

test('contratação já encerrada: aulas futuras confirmadas podem ser canceladas (correção)', async () => {
  await seedContract('c3', 'completed', 'tina');
  await assertFails(cancelIn('bruno', 'c3', 'futura')); // terceiro
  await assertFails(cancelIn('ana', 'c3', 'passada')); // aula que já aconteceu
  await assertSucceeds(cancelIn('tina', 'c3', 'futura'));
  // Nada além do cancelamento: confirmar ou editar segue negado.
  await assertFails(updateDoc(doc(db('ana'), 'contracts/c3/proposals/passada'),
    { note: 'alterada', updatedAt: serverTimestamp() }));
});

test('registro da Google Agenda foi removido (negado por padrão)', async () => {
  await assertFails(setDoc(doc(db('ana'), 'users/ana/calendarSync/futura'),
    { contractId: 'c1', status: 'added', syncedAt: serverTimestamp() }));
  await assertFails(getDoc(doc(db('ana'), 'users/ana/calendarSync/futura')));
});
