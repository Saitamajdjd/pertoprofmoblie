// Conta e privacidade: exclusão pelo titular, anonimização das contratações,
// avaliações privadas do aluno e aceite de nova versão dos documentos legais.
const { readFileSync } = require('node:fs');
const { test, before, beforeEach, after } = require('node:test');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, getDocs, updateDoc, deleteDoc, collection, query, where,
  serverTimestamp, Timestamp, writeBatch } = require('firebase/firestore');

let env;
before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-pertoprof',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') } });
});
after(async () => { if (env) await env.cleanup(); });

const anonStudent = { name: 'Usuário removido', city: '', state: '', bio: '', interests: [], goals: '' };
const anonTeacher = { publicName: 'Usuário removido', city: '', state: '' };
const at = (hours) => Timestamp.fromMillis(Date.now() + hours * 3600e3);

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const s = ctx.firestore();
    const userDoc = (uid, role) => ({ uid, fullName: uid === 'ana' ? 'Ana Silva' : 'Tina Costa',
      email: `${uid}@example.com`, role, city: 'Salvador', state: 'BA', createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(), termsVersion: '2026-10-15', termsAcceptedAt: Timestamp.now() });
    await setDoc(doc(s, 'users/ana'), userDoc('ana', 'student'));
    await setDoc(doc(s, 'users/tina'), userDoc('tina', 'teacher'));
    await setDoc(doc(s, 'studentProfiles/ana'), { bio: 'Oi', interests: [], goals: '', updatedAt: Timestamp.now() });
    await setDoc(doc(s, 'teachers/tina'), { userId: 'tina', publicName: 'Tina Costa', active: true });
    await setDoc(doc(s, 'contracts/c1'), { studentId: 'ana', teacherId: 'tina', status: 'accepted',
      studentSnapshot: { name: 'Ana Silva', city: 'Salvador', state: 'BA', bio: 'Oi', interests: [], goals: '' },
      teacherSnapshot: { publicName: 'Tina Costa', city: 'Salvador', state: 'BA' }, message: '',
      endRequestedBy: null, createdAt: Timestamp.now(), updatedAt: Timestamp.now() });
    await setDoc(doc(s, 'contractLocks/ana_tina'), { studentId: 'ana', teacherId: 'tina', contractId: 'c1' });
    await setDoc(doc(s, 'contracts/c1/proposals/futura'), { studentId: 'ana', teacherId: 'tina',
      proposedBy: 'tina', startAt: at(48), endAt: at(49), meetingUrl: null, note: '', status: 'accepted',
      version: 1, responseNote: null, createdAt: Timestamp.now(), updatedAt: Timestamp.now() });
    await setDoc(doc(s, 'studentEvaluations/c0'), { studentId: 'ana', teacherId: 'tina', teacherName: 'Tina Costa',
      rating: 4, punctuality: 4, communication: 4, commitment: 4, comment: '', createdAt: Timestamp.now() });
  });
});

const db = (uid) => env.authenticatedContext(uid, { email: `${uid}@example.com`, email_verified: true }).firestore();

test('cada um exclui apenas os próprios dados de perfil', async () => {
  await assertFails(deleteDoc(doc(db('tina'), 'users/ana')));
  await assertFails(deleteDoc(doc(db('ana'), 'teachers/tina')));
  await assertFails(deleteDoc(doc(db('tina'), 'studentProfiles/ana')));
  await assertSucceeds(deleteDoc(doc(db('ana'), 'studentProfiles/ana')));
  await assertSucceeds(deleteDoc(doc(db('tina'), 'teachers/tina')));
  await assertSucceeds(deleteDoc(doc(db('ana'), 'users/ana')));
});

test('exclusão: aluna encerra e anonimiza a contratação, cancela aula e avisa', async () => {
  const s = db('ana');
  const batch = writeBatch(s);
  batch.update(doc(s, 'contracts/c1'), { status: 'cancelled', closedBy: 'ana',
    closedReason: 'accountDeleted', studentSnapshot: anonStudent, updatedAt: serverTimestamp() });
  batch.delete(doc(s, 'contractLocks/ana_tina'));
  batch.update(doc(s, 'contracts/c1/proposals/futura'), { status: 'cancelled', responseNote: 'Conta excluída.',
    cancelledBy: 'ana', cancelledAt: serverTimestamp(), updatedAt: serverTimestamp() });
  for (const [type, proposalId] of [['accountDeleted', null], ['proposalCancelled', 'futura']]) {
    batch.set(doc(collection(s, 'users/tina/notifications')), { type, actorId: 'ana',
      actorName: 'Usuário removido', contractId: 'c1', proposalId, read: false, createdAt: serverTimestamp() });
  }
  await assertSucceeds(batch.commit());
  // A professora continua lendo a contratação (histórico), sem dados da aluna.
  const c = (await getDoc(doc(db('tina'), 'contracts/c1'))).data();
  if (c.studentSnapshot.name !== 'Usuário removido' || c.teacherSnapshot.publicName !== 'Tina Costa') {
    throw new Error('anonimização incorreta');
  }
});

test('anonimização: só os próprios dados, completa e com o motivo correto', async () => {
  const close = (uid, data) => updateDoc(doc(db(uid), 'contracts/c1'), { closedBy: uid,
    closedReason: 'accountDeleted', updatedAt: serverTimestamp(), ...data });
  // Ainda aberta sem remover a trava: negado.
  await assertFails(close('ana', { status: 'cancelled', studentSnapshot: anonStudent }));
  // Professora tentando apagar os dados da aluna: negado.
  await assertFails(close('tina', { teacherSnapshot: anonTeacher, studentSnapshot: anonStudent }));
  // Anonimização parcial (mantém a cidade): negado.
  await assertFails(close('ana', { status: 'cancelled',
    studentSnapshot: { ...anonStudent, city: 'Salvador' } }));
  // Contratação já concluída: anonimiza sem mudar o estado.
  await env.withSecurityRulesDisabled((ctx) =>
    updateDoc(doc(ctx.firestore(), 'contracts/c1'), { status: 'completed' }));
  await assertFails(close('tina', { status: 'cancelled', teacherSnapshot: anonTeacher }));
  await assertSucceeds(close('tina', { teacherSnapshot: anonTeacher }));
});

test('avaliações privadas do aluno: removíveis por ele só após apagar o cadastro', async () => {
  const mine = query(collection(db('ana'), 'studentEvaluations'), where('studentId', '==', 'ana'));
  await assertFails(getDocs(mine));
  await assertFails(deleteDoc(doc(db('ana'), 'studentEvaluations/c0')));
  await assertSucceeds(deleteDoc(doc(db('ana'), 'users/ana')));
  await assertSucceeds(getDocs(mine));
  await assertSucceeds(deleteDoc(doc(db('ana'), 'studentEvaluations/c0')));
});

test('aceite da nova versão dos Termos e da Política', async () => {
  const accept = (data) => updateDoc(doc(db('ana'), 'users/ana'),
    { updatedAt: serverTimestamp(), ...data });
  await assertFails(accept({ termsVersion: 'qualquer', termsAcceptedAt: serverTimestamp() }));
  await assertFails(accept({ termsVersion: '2026-11-28', termsAcceptedAt: Timestamp.fromMillis(0) }));
  await assertFails(accept({ termsAcceptedAt: Timestamp.fromMillis(0) }));
  await assertSucceeds(accept({ termsVersion: '2026-11-28', termsAcceptedAt: serverTimestamp() }));
  await assertFails(updateDoc(doc(db('tina'), 'users/ana'),
    { termsVersion: '2026-11-28', termsAcceptedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
});
