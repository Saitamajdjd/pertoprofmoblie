// Etapa C: contratação, chat, propostas, notificações, encerramento bilateral,
// avaliações (públicas e privadas), favoritos, perfil do aluno e denúncias.
// As escritas reproduzem lib/features/contracts/data/contracts_repository.dart.
const { readFileSync } = require('node:fs');
const assert = require('node:assert/strict');
const { test, before, beforeEach, after } = require('node:test');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, getDocs, updateDoc, deleteDoc, collection, collectionGroup, query,
  where, orderBy, limit, writeBatch, serverTimestamp, Timestamp, runTransaction } = require('firebase/firestore');
const { user, teacher } = require('./fixtures.cjs');

let env;
before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-pertoprof',
    firestore: { rules: readFileSync('firestore.rules', 'utf8') } });
});
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const s = ctx.firestore();
    // aluna "ana", aluno "bruno", professora "tina", professor "tito".
    await setDoc(doc(s, 'users/ana'), user('student', 'ana', { fullName: 'Ana Silva' }));
    await setDoc(doc(s, 'users/bruno'), user('student', 'bruno', { fullName: 'Bruno Lima' }));
    await setDoc(doc(s, 'users/tina'), user('teacher', 'tina', { fullName: 'Tina Costa' }));
    await setDoc(doc(s, 'users/tito'), user('teacher', 'tito', { fullName: 'Tito Reis' }));
    await setDoc(doc(s, 'teachers/tina'), teacher('tina', { publicName: 'Tina Costa' }));
    await setDoc(doc(s, 'teachers/tito'), teacher('tito', { publicName: 'Tito Reis' }));
  });
});
after(async () => { if (env) await env.cleanup(); });

const db = (uid, verified = true) => env.authenticatedContext(uid,
  { email: `${uid}@example.com`, email_verified: verified }).firestore();
const future = (hours) => Timestamp.fromMillis(Date.now() + hours * 3600 * 1000);
const names = { ana: 'Ana Silva', bruno: 'Bruno Lima', tina: 'Tina Costa', tito: 'Tito Reis' };

function notification(store, batch, to, type, actor, contractId, proposalId = null) {
  batch.set(doc(collection(store, `users/${to}/notifications`)), { type, actorId: actor,
    actorName: names[actor], contractId, proposalId, read: false, createdAt: serverTimestamp() });
}

async function requestContract(student = 'ana', teacherId = 'tina', id = `c-${student}-${teacherId}`) {
  const store = db(student);
  const batch = writeBatch(store);
  batch.set(doc(store, `contracts/${id}`), { studentId: student, teacherId, status: 'pending',
    studentSnapshot: { name: names[student], city: 'Salvador', state: 'BA', bio: 'Quero passar no ENEM.',
      interests: ['Matemática'], goals: 'Melhorar em álgebra' },
    teacherSnapshot: { publicName: names[teacherId], city: 'Salvador', state: 'BA' },
    message: 'Olá! Gostaria de aulas.', endRequestedBy: null,
    createdAt: serverTimestamp(), updatedAt: serverTimestamp() });
  batch.set(doc(store, `contractLocks/${student}_${teacherId}`), { studentId: student, teacherId, contractId: id });
  notification(store, batch, teacherId, 'requestCreated', student, id);
  await batch.commit();
  return id;
}

async function respond(id, status, teacherId = 'tina', student = 'ana') {
  const store = db(teacherId);
  const batch = writeBatch(store);
  batch.update(doc(store, `contracts/${id}`), { status, updatedAt: serverTimestamp(), respondedAt: serverTimestamp() });
  if (status === 'declined') batch.delete(doc(store, `contractLocks/${student}_${teacherId}`));
  if (status === 'accepted') {
    batch.set(doc(collection(store, `contracts/${id}/messages`)), { senderId: teacherId, type: 'contractAccepted',
      text: '', proposalId: null, createdAt: serverTimestamp() });
  }
  notification(store, batch, student, status === 'accepted' ? 'requestAccepted' : 'requestDeclined', teacherId, id);
  return batch.commit();
}

const message = (store, id, sender, text) => setDoc(doc(collection(store, `contracts/${id}/messages`)),
  { senderId: sender, type: 'text', text, proposalId: null, createdAt: serverTimestamp() });

async function propose(id, by, pid = 'p1', extra = {}) {
  const store = db(by);
  const batch = writeBatch(store);
  batch.set(doc(store, `contracts/${id}/proposals/${pid}`), { studentId: 'ana', teacherId: 'tina', proposedBy: by,
    startAt: future(48), endAt: future(49), meetingUrl: by === 'tina' ? 'https://meet.example.com/abc' : null,
    note: '', status: 'pending', version: 1, responseNote: null,
    createdAt: serverTimestamp(), updatedAt: serverTimestamp(), ...extra });
  batch.set(doc(collection(store, `contracts/${id}/messages`)), { senderId: by, type: 'proposal', text: '',
    proposalId: pid, createdAt: serverTimestamp() });
  return batch.commit();
}

async function complete(id, requester = 'tina', confirmer = 'ana') {
  await assertSucceeds(updateDoc(doc(db(requester), `contracts/${id}`), { endRequestedBy: requester, endRequestedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  const store = db(confirmer);
  const batch = writeBatch(store);
  batch.update(doc(store, `contracts/${id}`), { status: 'completed', completedAt: serverTimestamp(), updatedAt: serverTimestamp() });
  batch.delete(doc(store, 'contractLocks/ana_tina'));
  return batch.commit();
}

function reviewTeacher(id, rating, student = 'ana', teacherId = 'tina') {
  const store = db(student);
  return runTransaction(store, async (tx) => {
    const tRef = doc(store, `teachers/${teacherId}`);
    const t = (await tx.get(tRef)).data();
    const sum = (t.ratingSum ?? 0) + rating;
    const count = t.ratingCount + 1;
    tx.set(doc(store, `teacherReviews/${id}`), { teacherId, rating, comment: 'Ótima professora.', createdAt: serverTimestamp() });
    tx.update(tRef, { ratingSum: sum, ratingCount: count, ratingAverage: sum / count, lastReviewId: id });
  });
}

const evaluation = (extra = {}) => ({ studentId: 'ana', teacherId: 'tina', teacherName: 'Tina Costa',
  rating: 4, punctuality: 5, communication: 4, commitment: 4, comment: 'Aluna dedicada.',
  createdAt: serverTimestamp(), ...extra });

// ------------------------------------------------------------- contratação
test('aluno solicita; professor recebe; terceiros não veem', async () => {
  const id = await assertSucceeds(requestContract());
  await assertSucceeds(getDoc(doc(db('tina'), `contracts/${id}`)));
  const received = await assertSucceeds(getDocs(query(collection(db('tina'), 'contracts'),
    where('teacherId', '==', 'tina'), orderBy('createdAt', 'desc'), limit(20))));
  assert.equal(received.size, 1);
  await assertSucceeds(getDocs(query(collection(db('ana'), 'contracts'), where('studentId', '==', 'ana'),
    orderBy('createdAt', 'desc'), limit(20))));
  await assertFails(getDoc(doc(db('bruno'), `contracts/${id}`)));
  await assertFails(getDoc(doc(db('tito'), `contracts/${id}`)));
  await assertFails(getDocs(query(collection(db('tito'), 'contracts'), where('teacherId', '==', 'tina'), limit(20))));
  const notes = await assertSucceeds(getDocs(collection(db('tina'), 'users/tina/notifications')));
  assert.equal(notes.docs[0].data().type, 'requestCreated');
  await assertFails(getDocs(collection(db('ana'), 'users/tina/notifications')));
});

test('solicitação duplicada é bloqueada enquanto pendente ou ativa', async () => {
  await requestContract('ana', 'tina', 'c1');
  await assertFails(requestContract('ana', 'tina', 'c2'));
  await respond('c1', 'accepted');
  await assertFails(requestContract('ana', 'tina', 'c3'));
  await assertSucceeds(requestContract('bruno', 'tina', 'c4'));
});

test('validações da criação: só aluno, dados próprios, professor ativo', async () => {
  await assertFails(requestContract('tito', 'tina'));
  const store = db('ana');
  const forged = async (patch) => {
    const batch = writeBatch(store);
    batch.set(doc(store, 'contracts/x'), { studentId: 'ana', teacherId: 'tina', status: 'pending',
      studentSnapshot: { name: 'Ana Silva', city: 'Salvador', state: 'BA', bio: '', interests: [], goals: '' },
      teacherSnapshot: { publicName: 'Tina Costa', city: 'Salvador', state: 'BA' },
      message: '', endRequestedBy: null, createdAt: serverTimestamp(), updatedAt: serverTimestamp(), ...patch });
    batch.set(doc(store, 'contractLocks/ana_tina'), { studentId: 'ana', teacherId: 'tina', contractId: 'x' });
    return batch.commit();
  };
  await assertFails(forged({ status: 'accepted' }));
  await assertFails(forged({ studentId: 'bruno' }));
  await assertFails(forged({ studentSnapshot: { name: 'Outra Pessoa', city: 'Salvador', state: 'BA', bio: '', interests: [], goals: '' } }));
  await assertFails(forged({ teacherSnapshot: { publicName: 'Falso', city: 'Salvador', state: 'BA' } }));
  await assertFails(forged({ email: 'ana@example.com' }));
  await assertSucceeds(forged({}));
});

test('professor pausado não recebe solicitações', async () => {
  await env.withSecurityRulesDisabled((ctx) => updateDoc(doc(ctx.firestore(), 'teachers/tina'), { active: false }));
  await assertFails(requestContract());
});

test('professor aceita ou recusa apenas solicitações destinadas a ele', async () => {
  const id = await requestContract();
  await assertFails(respond(id, 'accepted', 'tito'));
  await assertFails(updateDoc(doc(db('ana'), `contracts/${id}`), { status: 'accepted', updatedAt: serverTimestamp(), respondedAt: serverTimestamp() }));
  await assertSucceeds(respond(id, 'declined'));
  const status = (await getDoc(doc(db('ana'), `contracts/${id}`))).data().status;
  assert.equal(status, 'declined');
  // Recusa libera nova solicitação.
  await assertSucceeds(requestContract('ana', 'tina', 'c-nova'));
});

test('recusar sem remover a trava é negado (evita bloqueio permanente)', async () => {
  const id = await requestContract();
  await assertFails(updateDoc(doc(db('tina'), `contracts/${id}`), { status: 'declined', updatedAt: serverTimestamp(), respondedAt: serverTimestamp() }));
});

test('aluno cancela somente solicitação pendente', async () => {
  const id = await requestContract();
  const store = db('ana');
  const batch = writeBatch(store);
  batch.update(doc(store, `contracts/${id}`), { status: 'cancelled', updatedAt: serverTimestamp() });
  batch.delete(doc(store, 'contractLocks/ana_tina'));
  await assertSucceeds(batch.commit());
  await assertFails(updateDoc(doc(db('ana'), `contracts/${id}`), { status: 'pending', updatedAt: serverTimestamp() }));
});

// --------------------------------------------------------------------- chat
test('chat: só participantes de contratação aceita leem e enviam', async () => {
  const id = await requestContract();
  await assertFails(message(db('ana'), id, 'ana', 'Oi antes do aceite'));
  await respond(id, 'accepted');
  await assertSucceeds(message(db('ana'), id, 'ana', 'Oi, professora!'));
  await assertSucceeds(message(db('tina'), id, 'tina', 'Olá, Ana. Veja https://meet.example.com/x'));
  const list = await assertSucceeds(getDocs(query(collection(db('tina'), `contracts/${id}/messages`), orderBy('createdAt'))));
  assert.equal(list.size, 3);
  await assertFails(getDocs(collection(db('bruno'), `contracts/${id}/messages`)));
  await assertFails(message(db('bruno'), id, 'bruno', 'invasão'));
  await assertFails(message(db('ana'), id, 'tina', 'me passando pela professora'));
  const msg = list.docs[1];
  await assertFails(updateDoc(doc(db('ana'), `contracts/${id}/messages/${msg.id}`), { text: 'editado' }));
  await assertFails(deleteDoc(doc(db('tina'), `contracts/${id}/messages/${msg.id}`)));
});

test('contratação recusada não libera chat', async () => {
  const id = await requestContract();
  await respond(id, 'declined');
  await assertFails(message(db('ana'), id, 'ana', 'Oi'));
  await assertFails(message(db('tina'), id, 'tina', 'Oi'));
});

// ---------------------------------------------------------------- horários
test('propostas: aluno propõe, professor aceita com link; proponente não se autoaceita', async () => {
  const id = await requestContract();
  await respond(id, 'accepted');
  await assertSucceeds(propose(id, 'ana'));
  const ref = (u) => doc(db(u), `contracts/${id}/proposals/p1`);
  await assertFails(updateDoc(ref('ana'), { status: 'accepted', respondedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref('tina'), { status: 'accepted', meetingUrl: 'javascript:alert(1)', respondedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref('tina'), { status: 'accepted', meetingUrl: 'https://meet.example.com/aula', respondedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref('ana'), { status: 'declined', responseNote: '', respondedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  const agenda = await assertSucceeds(getDocs(query(collectionGroup(db('tina'), 'proposals'),
    where('teacherId', '==', 'tina'), where('status', '==', 'accepted'), orderBy('startAt'))));
  assert.equal(agenda.size, 1);
  await assertFails(getDocs(query(collectionGroup(db('tito'), 'proposals'), where('teacherId', '==', 'tina'))));
});

test('propostas: professor edita, aluno pede alteração, recusa e versões', async () => {
  const id = await requestContract();
  await respond(id, 'accepted');
  await propose(id, 'tina');
  const ref = (u) => doc(db(u), `contracts/${id}/proposals/p1`);
  await assertSucceeds(updateDoc(ref('ana'), { status: 'changeRequested', responseNote: 'Pode ser às 15h?', respondedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref('ana'), { status: 'accepted', respondedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref('tina'), { startAt: future(50), endAt: future(51), status: 'pending', version: 5, responseNote: null, updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref('tina'), { startAt: future(50), endAt: future(51), status: 'pending', version: 2, responseNote: null, updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref('ana'), { startAt: future(60), updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref('ana'), { status: 'declined', responseNote: '', respondedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  // Proposta recusada não pode ser confirmada depois.
  await assertFails(updateDoc(ref('ana'), { status: 'accepted', respondedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  await assertFails(updateDoc(ref('tina'), { startAt: future(70), endAt: future(71), status: 'pending', version: 3, responseNote: null, updatedAt: serverTimestamp() }));
});

test('propostas: horários inválidos e propostas vencidas são recusados', async () => {
  const id = await requestContract();
  await respond(id, 'accepted');
  await assertFails(propose(id, 'tina', 'passado', { startAt: future(-2), endAt: future(-1) }));
  await assertFails(propose(id, 'tina', 'invertido', { startAt: future(5), endAt: future(4) }));
  await assertFails(propose(id, 'tina', 'longo', { startAt: future(5), endAt: future(20) }));
  await assertFails(propose(id, 'tina', 'url', { meetingUrl: 'meet sem protocolo' }));
  await assertFails(propose(id, 'bruno', 'terceiro'));
  await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), `contracts/${id}/proposals/vencida`), {
    studentId: 'ana', teacherId: 'tina', proposedBy: 'tina', startAt: future(-1), endAt: future(0),
    meetingUrl: null, note: '', status: 'pending', version: 1, responseNote: null,
    createdAt: Timestamp.now(), updatedAt: Timestamp.now() }));
  await assertFails(updateDoc(doc(db('ana'), `contracts/${id}/proposals/vencida`),
    { status: 'accepted', respondedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
});

// ------------------------------------------------------------ encerramento
test('encerramento exige confirmação da outra parte', async () => {
  const id = await requestContract();
  await respond(id, 'accepted');
  const ref = (u) => doc(db(u), `contracts/${id}`);
  // Ninguém conclui sozinho.
  await assertFails(updateDoc(ref('tina'), { status: 'completed', completedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(ref('tina'), { endRequestedBy: 'tina', endRequestedAt: serverTimestamp(), updatedAt: serverTimestamp() }));
  const tina = db('tina');
  const selfConfirm = writeBatch(tina);
  selfConfirm.update(doc(tina, `contracts/${id}`), { status: 'completed', completedAt: serverTimestamp(), updatedAt: serverTimestamp() });
  selfConfirm.delete(doc(tina, 'contractLocks/ana_tina'));
  await assertFails(selfConfirm.commit());
  // Discordância: a aluna recusa o pedido e a contratação segue ativa.
  await assertSucceeds(updateDoc(ref('ana'), { endRequestedBy: null, endRequestedAt: null, updatedAt: serverTimestamp() }));
  await assertSucceeds(complete(id, 'ana', 'tina'));
  assert.equal((await getDoc(ref('ana'))).data().status, 'completed');
  await assertFails(message(db('ana'), id, 'ana', 'após o fim'));
  await assertSucceeds(requestContract('ana', 'tina', 'c-recontratacao'));
});

// ---------------------------------------------------------------- avaliações
test('aluno avalia professor após conclusão; média atualizada e sem duplicidade', async () => {
  const id = await requestContract();
  await respond(id, 'accepted');
  await assertFails(reviewTeacher(id, 5));
  await complete(id);
  await assertFails(reviewTeacher(id, 5, 'bruno'));
  await assertSucceeds(reviewTeacher(id, 4));
  const t = (await getDoc(doc(db('bruno'), 'teachers/tina'))).data();
  assert.deepEqual([t.ratingCount, t.ratingSum, t.ratingAverage], [1, 4, 4]);
  await assertFails(reviewTeacher(id, 5));
  await assertFails(updateDoc(doc(db('ana'), `teacherReviews/${id}`), { rating: 1 }));
});

test('média não pode ser forjada sem avaliação real', async () => {
  const id = await requestContract();
  await respond(id, 'accepted');
  await complete(id);
  const ana = db('ana');
  const tRef = doc(ana, 'teachers/tina');
  await assertFails(updateDoc(tRef, { ratingSum: 5, ratingCount: 1, ratingAverage: 5, lastReviewId: id }));
  const batch = writeBatch(ana);
  batch.set(doc(ana, `teacherReviews/${id}`), { teacherId: 'tina', rating: 2, comment: '', createdAt: serverTimestamp() });
  batch.update(tRef, { ratingSum: 5, ratingCount: 1, ratingAverage: 5, lastReviewId: id });
  await assertFails(batch.commit());
});

test('privacidade das avaliações do professor', async () => {
  const id = await requestContract();
  await respond(id, 'accepted');
  await complete(id);
  await reviewTeacher(id, 5);
  const byTeacher = query(collection(db('bruno'), 'teacherReviews'), where('teacherId', '==', 'tina'), orderBy('createdAt', 'desc'), limit(20));
  const list = await assertSucceeds(getDocs(byTeacher));
  assert.equal(list.size, 1);
  assert.equal('studentId' in list.docs[0].data(), false);
  await assertSucceeds(getDoc(doc(db('ana'), `teacherReviews/${id}`)));
  await assertFails(getDoc(doc(db('tina'), `teacherReviews/${id}`)));
  await assertFails(getDocs(query(collection(db('tina'), 'teacherReviews'), where('teacherId', '==', 'tina'), limit(20))));
  await assertFails(getDocs(query(collection(db('tito'), 'teacherReviews'), where('teacherId', '==', 'tina'), limit(20))));
});

test('avaliação privada do aluno: só professor da contratação concluída cria; só professores leem', async () => {
  const id = await requestContract();
  await respond(id, 'accepted');
  const ref = (u) => doc(db(u), `studentEvaluations/${id}`);
  await assertFails(setDoc(ref('tina'), evaluation()));
  await complete(id);
  await assertFails(setDoc(ref('tito'), evaluation({ teacherId: 'tito', teacherName: 'Tito Reis' })));
  await assertFails(setDoc(ref('tina'), evaluation({ rating: 6 })));
  await assertFails(setDoc(ref('tina'), evaluation({ teacherName: 'Outro Nome' })));
  await assertSucceeds(setDoc(ref('tina'), evaluation()));
  await assertFails(setDoc(ref('tina'), evaluation({ rating: 1 })));
  await assertSucceeds(getDoc(ref('tito')));
  await assertSucceeds(getDocs(query(collection(db('tito'), 'studentEvaluations'), where('studentId', '==', 'ana'), orderBy('createdAt', 'desc'), limit(20))));
  await assertFails(getDoc(ref('ana')));
  await assertFails(getDoc(ref('bruno')));
  await assertFails(updateDoc(ref('tito'), { comment: 'alterado' }));
});

// ------------------------------------------------------------- notificações
test('notificações: privadas, sem falsificação e marcadas como lidas pelo dono', async () => {
  const id = await requestContract();
  const own = await getDocs(collection(db('tina'), 'users/tina/notifications'));
  const nid = own.docs[0].id;
  await assertSucceeds(updateDoc(doc(db('tina'), `users/tina/notifications/${nid}`), { read: true }));
  await assertFails(updateDoc(doc(db('tina'), `users/tina/notifications/${nid}`), { type: 'outro' }));
  await assertFails(updateDoc(doc(db('ana'), `users/tina/notifications/${nid}`), { read: true }));
  // Terceiro não notifica, nem com nome falso.
  const fake = (store, actor, name) => setDoc(doc(collection(store, 'users/tina/notifications')), {
    type: 'newMessage', actorId: actor, actorName: name, contractId: id, proposalId: null, read: false, createdAt: serverTimestamp() });
  await assertFails(fake(db('bruno'), 'bruno', 'Bruno Lima'));
  await assertFails(fake(db('ana'), 'ana', 'Suporte PertoProf'));
  await assertSucceeds(fake(db('ana'), 'ana', 'Ana Silva'));
});

// ---------------------------------------------------------------- favoritos
test('favoritos: só o próprio aluno grava e lê; professores não usam', async () => {
  const ref = (u, owner = u) => doc(db(u), `users/${owner}/favorites/tina`);
  await assertSucceeds(setDoc(ref('ana'), { teacherId: 'tina', createdAt: serverTimestamp() }));
  await assertSucceeds(getDocs(collection(db('ana'), 'users/ana/favorites')));
  await assertFails(getDocs(collection(db('bruno'), 'users/ana/favorites')));
  await assertFails(setDoc(ref('bruno', 'ana'), { teacherId: 'tina', createdAt: serverTimestamp() }));
  await assertFails(setDoc(doc(db('tito'), 'users/tito/favorites/tina'), { teacherId: 'tina', createdAt: serverTimestamp() }));
  await assertFails(setDoc(doc(db('ana'), 'users/ana/favorites/inexistente'), { teacherId: 'inexistente', createdAt: serverTimestamp() }));
  await assertSucceeds(deleteDoc(ref('ana')));
});

// ------------------------------------------------------- perfil e denúncias
test('perfil público do aluno é privado ao dono; denúncias só podem ser criadas', async () => {
  const profile = { bio: 'Estudo para o ENEM.', interests: ['Matemática'], goals: 'Aprovação', updatedAt: serverTimestamp() };
  await assertSucceeds(setDoc(doc(db('ana'), 'studentProfiles/ana'), profile));
  await assertFails(getDoc(doc(db('tina'), 'studentProfiles/ana')));
  await assertFails(setDoc(doc(db('tina'), 'studentProfiles/tina'), profile));
  const report = { reporterId: 'ana', targetType: 'teacherReview', targetId: 'c1', reason: 'Conteúdo ofensivo', createdAt: serverTimestamp() };
  await assertSucceeds(setDoc(doc(collection(db('ana'), 'reports')), report));
  await assertFails(setDoc(doc(collection(db('ana'), 'reports')), { ...report, reporterId: 'bruno' }));
  await assertFails(getDocs(collection(db('ana'), 'reports')));
});

test('usuário sem e-mail verificado não usa a Etapa C', async () => {
  const store = db('ana', false);
  const batch = writeBatch(store);
  batch.set(doc(store, 'contracts/u1'), { studentId: 'ana', teacherId: 'tina', status: 'pending',
    studentSnapshot: { name: 'Ana Silva', city: 'Salvador', state: 'BA', bio: '', interests: [], goals: '' },
    teacherSnapshot: { publicName: 'Tina Costa', city: 'Salvador', state: 'BA' },
    message: '', endRequestedBy: null, createdAt: serverTimestamp(), updatedAt: serverTimestamp() });
  batch.set(doc(store, 'contractLocks/ana_tina'), { studentId: 'ana', teacherId: 'tina', contractId: 'u1' });
  await assertFails(batch.commit());
  await assertFails(setDoc(doc(store, 'users/ana/favorites/tina'), { teacherId: 'tina', createdAt: serverTimestamp() }));
});
