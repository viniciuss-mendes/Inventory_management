// Tests of firestore.rules against the Firestore emulator. See the README.
import { readFileSync } from 'node:fs';
import test, { beforeEach } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  arrayRemove,
  arrayUnion,
  collection,
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  setLogLevel,
  Timestamp,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

setLogLevel('silent');
const env = await initializeTestEnvironment({
  projectId: 'demo-inventory',
  firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
});

const inDays = (days) => Timestamp.fromMillis(Date.now() + days * 86400000);
const person = (id) => ({ nome: id.toUpperCase(), email: `${id}@x.com` });
const invite = (extra) => ({
  espacoId: 's1', espacoNome: 'Loja', tipo: 'negocio', email: 'guest@x.com', papel: 'participante',
  autorNome: 'OWNER', expiraEm: inDays(6), ...extra,
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (c) => {
    const db = c.firestore();
    for (const id of ['owner', 'admin', 'member', 'guest', 'stranger']) {
      await setDoc(doc(db, 'users', id), person(id));
    }
    await setDoc(doc(db, 'espacos/s1'), {
      nome: 'Loja', tipo: 'negocio', dono: 'owner', admins: ['admin'],
      membrosIds: ['owner', 'admin', 'member'],
      membros: { owner: person('owner'), admin: person('admin'), member: person('member') },
      criadoEm: Timestamp.now(),
    });
    await setDoc(doc(db, 'espacos/s1/produtos/p1'), { nome: 'x', setor: 's', custo: 2, quantidade: 5, ultimaMovimentacao: 'm0' });
    await setDoc(doc(db, 'espacos/s1/movimentacoes/m0'), { produtoId: 'p1', produtoNome: 'x', tipo: 'ajuste', quantidade: 5, saldo: 5, motivo: 'i', custo: 2, usuarioId: 'owner', usuarioNome: 'OWNER', data: Timestamp.now() });
    await setDoc(doc(db, 'espacos/s1/lista/l1'), { nome: 'x', quantidade: 1, comprado: false, autorNome: 'OWNER', criadoEm: Timestamp.now() });
    await setDoc(doc(db, 'convites/c1'), invite());
    await setDoc(doc(db, 'convites/cAdmin'), invite({ email: 'stranger@x.com', papel: 'admin' }));
    await setDoc(doc(db, 'convites/cOld'), invite({ expiraEm: inDays(-1) }));
  });
});

const as = (uid, verified = true, email = `${uid}@x.com`) =>
  env.authenticatedContext(uid, { email, email_verified: verified }).firestore();
const anon = () => env.unauthenticatedContext().firestore();
const space = (db) => doc(db, 'espacos/s1');

const mov = (extra) => ({ produtoId: 'p1', produtoNome: 'x', tipo: 'saida', quantidade: -2, saldo: 3, motivo: 'Venda', custo: 2, usuarioId: 'member', usuarioNome: 'MEMBER', data: serverTimestamp(), ...extra });
function move(db, m = {}, p = {}, id = 'm1') {
  const b = writeBatch(db);
  b.update(doc(db, 'espacos/s1/produtos/p1'), { quantidade: 3, ultimaMovimentacao: id, ...p });
  b.set(doc(db, 'espacos/s1/movimentacoes', id), mov(m));
  return b.commit();
}
function create(db, p = {}, m = {}) {
  const b = writeBatch(db);
  b.set(doc(db, 'espacos/s1/produtos/n'), { nome: 'n', setor: 's', codigo: '789', minimo: 2, custo: 12.5, lote: 1, unidade: 'kg', imagem: 'arroz', quantidade: 4, validade: Timestamp.now(), ultimaMovimentacao: 'mn', ...p });
  b.set(doc(db, 'espacos/s1/movimentacoes/mn'), mov({ produtoId: 'n', produtoNome: 'n', tipo: 'ajuste', quantidade: 4, saldo: 4, custo: 12.5, motivo: 'Estoque inicial', ...m }));
  return b.commit();
}
function join(db, uid, inviteId, { entry = {}, admins, use = true, spaceId = 's1' } = {}) {
  const b = writeBatch(db);
  b.update(doc(db, 'espacos', spaceId), {
    membrosIds: arrayUnion(uid),
    [`membros.${uid}`]: { ...person(uid), convite: inviteId, ...entry },
    ...(admins ? { admins: arrayUnion(uid) } : {}),
  });
  if (use) b.delete(doc(db, 'convites', inviteId));
  return b.commit();
}
const remove = (db, uid) => updateDoc(space(db), {
  membrosIds: arrayRemove(uid), admins: arrayRemove(uid), [`membros.${uid}`]: deleteField(),
});

test('sign-up: own profile, own email, nothing else', async () => {
  const me = as('new');
  const ok = person('new');
  await assertFails(setDoc(doc(me, 'users/other'), ok));
  await assertFails(setDoc(doc(me, 'users/new'), { ...ok, email: 'forged@x.com' }));
  await assertFails(setDoc(doc(me, 'users/new'), { ...ok, role: 'Administrador' }));
  await assertFails(setDoc(doc(me, 'users/new'), { ...ok, nome: '' }));
  await assertFails(setDoc(doc(me, 'users/new'), { ...ok, nome: 'n'.repeat(201) }));
  await assertSucceeds(getDoc(doc(me, 'users/new')));
  await assertSucceeds(setDoc(doc(me, 'users/new'), ok));
  await assertFails(getDoc(doc(me, 'users/owner')));
  await assertFails(getDocs(collection(me, 'users')));
});

test('anyone with a confirmed email starts a space, alone and as owner', async () => {
  const ok = { nome: 'Casa', tipo: 'casa', dono: 'guest', admins: [], membrosIds: ['guest'], membros: { guest: person('guest') }, criadoEm: serverTimestamp() };
  const add = (db, extra = {}) => setDoc(doc(db, 'espacos/new'), { ...ok, ...extra });
  await assertFails(add(as('guest', false)));
  await assertFails(add(as('guest'), { tipo: 'banco' }));
  await assertFails(add(as('guest'), { nome: 'n'.repeat(61) }));
  await assertFails(add(as('guest'), { dono: 'owner' }));
  await assertFails(add(as('guest'), { membrosIds: ['guest', 'owner'] }));
  await assertFails(add(as('guest'), { membros: { guest: { nome: 'OWNER', email: 'guest@x.com' } } }));
  await assertFails(add(as('guest'), { extra: 1 }));
  await assertSucceeds(add(as('guest')));
  await assertSucceeds(getDocs(query(collection(as('guest'), 'espacos'), where('membrosIds', 'array-contains', 'guest'))));
});

test('a space is invisible to everyone else', async () => {
  for (const db of [anon(), as('stranger'), as('member', false)]) {
    await assertFails(getDoc(space(db)));
    await assertFails(getDocs(collection(db, 'espacos/s1/produtos')));
    await assertFails(getDocs(collection(db, 'espacos/s1/movimentacoes')));
    await assertFails(getDocs(collection(db, 'espacos/s1/lista')));
    await assertFails(move(db));
  }
  await assertFails(getDocs(collection(as('stranger'), 'espacos')));
  await assertSucceeds(getDoc(space(as('member'))));
  await assertSucceeds(getDocs(collection(as('member'), 'espacos/s1/produtos')));
});

test('managers rename the space and change roles', async () => {
  await assertSucceeds(updateDoc(space(as('admin')), { nome: 'Loja 2' }));
  await assertFails(updateDoc(space(as('member')), { nome: 'Minha' }));
  await assertFails(updateDoc(space(as('owner')), { tipo: 'casa' }));
  await assertFails(updateDoc(space(as('admin')), { dono: 'admin' }));
  await assertFails(updateDoc(space(as('member')), { admins: arrayUnion('member') }));
  await assertFails(updateDoc(space(as('admin')), { admins: arrayUnion('stranger') }));
  await assertFails(updateDoc(space(as('admin')), { admins: arrayUnion('owner') }));
  await assertFails(updateDoc(space(as('admin')), { 'membros.member.nome': 'Outro' }));
  await assertSucceeds(updateDoc(space(as('owner')), { admins: arrayUnion('member') }));
  await assertSucceeds(updateDoc(space(as('owner')), { admins: arrayRemove('admin') }));
  await assertFails(deleteDoc(space(as('owner'))));
});

test('people leave, managers remove, the owner stays', async () => {
  await assertFails(remove(as('member'), 'admin'));
  await assertFails(remove(as('admin'), 'owner'));
  await assertFails(remove(as('owner'), 'owner'));
  await assertFails(updateDoc(space(as('owner')), { membrosIds: arrayRemove('member') }));
  await assertFails(updateDoc(space(as('owner')), { 'membros.member': deleteField() }));
  await assertSucceeds(remove(as('member'), 'member'));
  await assertFails(getDoc(space(as('member'))));
  await assertSucceeds(remove(as('owner'), 'admin'));
});

test('only managers invite, for at most a week', async () => {
  const add = (db, extra = {}) => setDoc(doc(db, 'convites/new'), invite({ email: 'new@x.com', ...extra }));
  await assertFails(add(as('member'), { autorNome: 'MEMBER' }));
  await assertFails(add(as('stranger'), { autorNome: 'STRANGER' }));
  await assertFails(add(as('owner', false)));
  await assertFails(add(as('owner'), { papel: 'dono' }));
  await assertFails(add(as('owner'), { email: 'NEW@x.com' }));
  await assertFails(add(as('owner'), { email: 'not an email' }));
  await assertFails(add(as('owner'), { expiraEm: inDays(30) }));
  await assertFails(add(as('owner'), { espacoNome: 'Outra' }));
  await assertFails(add(as('owner'), { autorNome: 'ADMIN' }));
  await assertFails(add(as('owner'), { espacoId: 'missing' }));
  await assertSucceeds(add(as('owner')));
  await assertFails(updateDoc(doc(as('owner'), 'convites/new'), { papel: 'admin' }));
});

test('invitations are seen by the person invited and by managers', async () => {
  const to = (db, email) => getDocs(query(collection(db, 'convites'), where('email', '==', email)));
  const of = (db) => getDocs(query(collection(db, 'convites'), where('espacoId', '==', 's1')));
  await assertSucceeds(to(as('guest'), 'guest@x.com'));
  await assertFails(to(as('guest', false), 'guest@x.com'));
  await assertFails(to(as('member'), 'guest@x.com'));
  await assertFails(getDocs(collection(as('guest'), 'convites')));
  await assertSucceeds(of(as('admin')));
  await assertFails(of(as('member')));
  await assertFails(deleteDoc(doc(as('member'), 'convites/c1')));
  await assertSucceeds(deleteDoc(doc(as('guest'), 'convites/c1')));
  await assertSucceeds(deleteDoc(doc(as('admin'), 'convites/cAdmin')));
});

test('joining takes a valid invitation, once, with its role', async () => {
  await assertFails(join(as('guest'), 'guest', 'cAdmin'));
  await assertFails(join(as('guest'), 'guest', 'cOld'));
  await assertFails(join(as('guest'), 'guest', 'missing'));
  await assertFails(join(as('guest', false), 'guest', 'c1'));
  await assertFails(join(as('guest'), 'guest', 'c1', { use: false }));
  await assertFails(join(as('guest'), 'guest', 'c1', { admins: true }));
  await assertFails(join(as('guest'), 'guest', 'c1', { entry: { nome: 'OWNER' } }));
  await assertFails(join(as('guest'), 'guest', 'c1', { entry: { email: 'owner@x.com' } }));
  await assertFails(join(as('guest'), 'stranger', 'c1'));
  await assertSucceeds(join(as('guest'), 'guest', 'c1'));
  await assertSucceeds(getDoc(space(as('guest'))));
  await assertFails(join(as('guest'), 'guest', 'c1'));
  await assertFails(join(as('stranger'), 'stranger', 'cAdmin'));
  await assertSucceeds(join(as('stranger'), 'stranger', 'cAdmin', { admins: true }));
});

test('an address with capital letters still gets its invitation', async () => {
  await assertSucceeds(join(as('guest', true, 'Guest@X.com'), 'guest', 'c1'));
});

test('products are created with their first history entry', async () => {
  const db = as('member');
  await assertFails(setDoc(doc(db, 'espacos/s1/produtos/n'), { nome: 'n', setor: 's', quantidade: 4, ultimaMovimentacao: 'none' }));
  await assertFails(create(db, { quantidade: 9 }));
  await assertFails(create(db, { custo: -1 }));
  await assertFails(create(db, { minimo: 'x' }));
  await assertFails(create(db, { unidade: 'arroba' }));
  await assertFails(create(db, { imagem: 'x'.repeat(41) }));
  await assertFails(create(db, { extra: 1 }));
  await assertFails(create(db, { codigo: '7'.repeat(201) }));
  await assertFails(create(db, { nome: '' }, { produtoNome: '' }));
  await assertSucceeds(create(db));
});

test('stock moves need a matching history entry', async () => {
  const db = as('member');
  const product = doc(db, 'espacos/s1/produtos/p1');
  await assertFails(updateDoc(product, { quantidade: 3 }));
  await assertFails(updateDoc(product, { quantidade: 3, ultimaMovimentacao: 'm0' }));
  await assertFails(setDoc(doc(db, 'espacos/s1/movimentacoes/loose'), mov()));
  await assertFails(move(db, { saldo: 4 }));
  await assertFails(move(db, { quantidade: -1 }));
  await assertFails(move(db, { tipo: 'entrada' }));
  await assertFails(move(db, { tipo: 'roubo' }));
  await assertFails(move(db, { custo: 1 }));
  await assertFails(move(db, { usuarioId: 'admin', usuarioNome: 'ADMIN' }));
  await assertFails(move(db, { usuarioNome: 'Outro' }));
  await assertFails(move(db, { data: Timestamp.fromDate(new Date(2020, 1, 1)) }));
  await assertFails(move(db, { quantidade: -6, saldo: -1 }, { quantidade: -1 }));
  await assertFails(move(db, {}, { nome: 'y' }));
  await assertSucceeds(move(db));
  await assertSucceeds(move(db, { tipo: 'entrada', quantidade: 7, saldo: 10, motivo: 'Compra' }, { quantidade: 10 }, 'm2'));
});

test('details are editable, the history is not, only managers delete', async () => {
  const db = as('member');
  await assertSucceeds(updateDoc(doc(db, 'espacos/s1/produtos/p1'), { nome: 'novo', minimo: 3, validade: deleteField() }));
  await assertFails(updateDoc(doc(as('owner'), 'espacos/s1/movimentacoes/m0'), { motivo: 'x' }));
  await assertFails(deleteDoc(doc(as('owner'), 'espacos/s1/movimentacoes/m0')));
  await assertFails(deleteDoc(doc(db, 'espacos/s1/produtos/p1')));
  await assertSucceeds(deleteDoc(doc(as('admin'), 'espacos/s1/produtos/p1')));
});

test('everyone in the space shares the shopping list', async () => {
  const db = as('member');
  const add = (extra = {}) => setDoc(doc(db, 'espacos/s1/lista/n'), { nome: 'Pão', quantidade: 2, comprado: false, autorNome: 'MEMBER', criadoEm: serverTimestamp(), ...extra });
  await assertFails(add({ quantidade: 0 }));
  await assertFails(add({ autorNome: 'OWNER' }));
  await assertFails(add({ nome: '' }));
  await assertFails(add({ extra: 1 }));
  await assertSucceeds(add());
  await assertSucceeds(updateDoc(doc(db, 'espacos/s1/lista/l1'), { comprado: true }));
  await assertFails(updateDoc(doc(db, 'espacos/s1/lista/l1'), { nome: 'y' }));
  await assertSucceeds(deleteDoc(doc(db, 'espacos/s1/lista/l1')));
});

test('the collections of earlier versions are closed', async () => {
  for (const path of ['estoque/p', 'movimentacoes/m']) {
    await assertFails(getDoc(doc(as('owner'), path)));
    await assertFails(setDoc(doc(as('owner'), path), { x: 1 }));
  }
});

test.after(() => env.cleanup());
