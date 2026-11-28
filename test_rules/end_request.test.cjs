// Pedido de encerramento com prazo de 24 h: aceitar, rejeitar ou encerramento
// automático sem resposta (registrado por qualquer parte, após o prazo).
const { readFileSync } = require('node:fs');
const { test, before, beforeEach, after } = require('node:test');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, collection, serverTimestamp, Timestamp, writeBatch } =
  require('firebase/firestore');

let env;
before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-pertoprof',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') } });
});
after(async () => { if (env) await env.cleanup(); });
const ago = (hours) => Timestamp.fromMillis(Date.now() - hours * 3600e3);
const ahead = (hours) => Timestamp.fromMillis(Date.now() + hours * 3600e3);

// Contratação ativa; [requestedHoursAgo] = null: sem pedido de encerramento.
async function seed(requestedHoursAgo) {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const s = ctx.firestore();
    await setDoc(doc(s, 'contracts/c1'), { studentId: 'ana', teacherId: 'tina', status: 'accepted',
      studentSnapshot: { name: 'Ana Silva', city: 'Salvador', state: 'BA', bio: '', interests: [], goals: '' },
      teacherSnapshot: { publicName: 'Tina Costa', city: 'Salvador', state: 'BA' }, message: '',
      endRequestedBy: requestedHoursAgo == null ? null : 'tina',
      ...(requestedHoursAgo == null ? {} : { endRequestedAt: ago(requestedHoursAgo) }),
      createdAt: Timestamp.now(), updatedAt: Timestamp.now() });
    await setDoc(doc(s, 'contractLocks/ana_tina'), { studentId: 'ana', teacherId: 'tina', contractId: 'c1' });
    await setDoc(doc(s, 'contracts/c1/proposals/futura'), { studentId: 'ana', teacherId: 'tina',
      proposedBy: 'tina', startAt: ahead(48), endAt: ahead(49), meetingUrl: null, note: '',
      status: 'accepted', version: 1, responseNote: null, createdAt: Timestamp.now(), updatedAt: Timestamp.now() });
  });
}
beforeEach(() => seed(null));

const db = (uid) => env.authenticatedContext(uid, { email: `${uid}@example.com`, email_verified: true }).firestore();
const contract = (uid) => doc(db(uid), 'contracts/c1');

// Encerramento (aceite ou automático) com as aulas futuras e os avisos.
function close(uid, resolution, notifyTypes) {
  const s = db(uid);
  const batch = writeBatch(s);
  batch.update(doc(s, 'contracts/c1'), { status: 'completed', completedAt: serverTimestamp(),
    endResolution: resolution, updatedAt: serverTimestamp() });
  batch.delete(doc(s, 'contractLocks/ana_tina'));
  batch.update(doc(s, 'contracts/c1/proposals/futura'), { status: 'cancelled',
    responseNote: 'Contratação encerrada.', cancelledBy: uid, cancelledAt: serverTimestamp(),
    updatedAt: serverTimestamp() });
  const name = uid === 'ana' ? 'Ana Silva' : 'Tina Costa';
  for (const [to, type] of notifyTypes) {
    batch.set(doc(collection(s, `users/${to}/notifications`)), { type, actorId: uid, actorName: name,
      contractId: 'c1', proposalId: null, read: false, createdAt: serverTimestamp() });
  }
  return batch.commit();
}

test('pedido registra o início do prazo com a hora do servidor', async () => {
  await assertFails(updateDoc(contract('tina'), { endRequestedBy: 'tina', updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(contract('tina'), { endRequestedBy: 'tina', endRequestedAt: ago(30),
    updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(contract('tina'), { endRequestedBy: 'tina',
    endRequestedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
});

test('dentro do prazo: rejeitar mantém a contratação e avisa quem pediu', async () => {
  await seed(2);
  const s = db('ana');
  const batch = writeBatch(s);
  batch.update(doc(s, 'contracts/c1'), { endRequestedBy: null, endRequestedAt: null,
    updatedAt: serverTimestamp() });
  batch.set(doc(collection(s, 'users/tina/notifications')), { type: 'endRejected', actorId: 'ana',
    actorName: 'Ana Silva', contractId: 'c1', proposalId: null, read: false, createdAt: serverTimestamp() });
  await assertSucceeds(batch.commit());
});

test('dentro do prazo: encerramento automático ainda não é permitido', async () => {
  await seed(2);
  await assertFails(close('tina', 'expired', [['ana', 'endExpired'], ['tina', 'endExpired']]));
  // Aceite da outra parte encerra na hora.
  await assertSucceeds(close('ana', 'accepted', [['tina', 'contractCompleted']]));
});

test('após 24 h sem resposta: encerramento automático por qualquer parte', async () => {
  await seed(25);
  // Rejeitar fora do prazo: negado.
  await assertFails(updateDoc(contract('ana'), { endRequestedBy: null, endRequestedAt: null,
    updatedAt: serverTimestamp() }));
  // Encerramento automático registrado por quem pediu, avisando as duas partes.
  await assertSucceeds(close('tina', 'expired', [['ana', 'endExpired'], ['tina', 'endExpired']]));
});

test('após o prazo, a outra parte também pode registrar o encerramento', async () => {
  await seed(25);
  await assertSucceeds(close('ana', 'expired', [['tina', 'endExpired'], ['ana', 'endExpired']]));
});

test('aviso para si mesmo só no encerramento automático', async () => {
  await seed(2);
  await assertFails(close('ana', 'accepted', [['ana', 'contractCompleted']]));
  await seed(25);
  await assertFails(close('tina', 'expired', [['tina', 'contractCompleted']]));
});
