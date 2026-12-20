// Tests of firestore.rules against the Firestore emulator. See the README.
import { readFileSync } from 'node:fs';
import test, { beforeEach } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
  setLogLevel,
  Timestamp,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

setLogLevel('silent');
const P = { pend: 'Aguardando permissão', emp: 'Funcionário', adm: 'Administrador' };
const env = await initializeTestEnvironment({
  projectId: 'demo-inventory',
  firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
});
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (c) => {
    const db = c.firestore();
    await setDoc(doc(db, 'users/admin'), { nome: 'A', email: 'a@x.com', role: P.adm });
    await setDoc(doc(db, 'users/emp'), { nome: 'E', email: 'e@x.com', role: P.emp });
    await setDoc(doc(db, 'users/pend'), { nome: 'P', email: 'p@x.com', role: P.pend });
    await setDoc(doc(db, 'estoque/p1'), { nome: 'x', setor: 's', quantidade: 5, ultimaMovimentacao: 'm0' });
    await setDoc(doc(db, 'movimentacoes/m0'), { produtoId: 'p1', produtoNome: 'x', tipo: 'ajuste', quantidade: 5, saldo: 5, motivo: 'i', usuarioId: 'emp', usuarioNome: 'E', data: Timestamp.now() });
  });
});
const as = (uid, email, verified = true) =>
  env.authenticatedContext(uid, { email, email_verified: verified }).firestore();
const emp = () => as('emp', 'e@x.com');
const admin = () => as('admin', 'a@x.com');
const pend = () => as('pend', 'p@x.com');
const anon = () => env.unauthenticatedContext().firestore();

const mov = (extra) => ({ produtoId: 'p1', produtoNome: 'x', tipo: 'saida', quantidade: -2, saldo: 3, motivo: 'Venda', usuarioId: 'emp', usuarioNome: 'E', data: serverTimestamp(), ...extra });
function move(db, m = {}, p = {}, id = 'm1') {
  const b = writeBatch(db);
  b.update(doc(db, 'estoque/p1'), { quantidade: 3, ultimaMovimentacao: id, ...p });
  b.set(doc(db, 'movimentacoes/' + id), mov(m));
  return b.commit();
}
function create(db, p = {}, m = {}) {
  const b = writeBatch(db);
  b.set(doc(db, 'estoque/n'), { nome: 'n', setor: 's', codigo: '789', minimo: 2, custo: 12.5, lote: 1, quantidade: 4, validade: Timestamp.now(), ultimaMovimentacao: 'mn', ...p });
  b.set(doc(db, 'movimentacoes/mn'), mov({ produtoId: 'n', produtoNome: 'n', tipo: 'ajuste', quantidade: 4, saldo: 4, motivo: 'Estoque inicial', ...m }));
  return b.commit();
}

test('anonymous and pending users see no stock data', async () => {
  for (const db of [anon(), pend()]) {
    await assertFails(getDocs(collection(db, 'estoque')));
    await assertFails(getDocs(collection(db, 'movimentacoes')));
  }
  await assertFails(getDoc(doc(anon(), 'users/emp')));
  await assertFails(move(pend(), { usuarioId: 'pend', usuarioNome: 'P' }));
});

test('a role gives no access before the email is confirmed', async () => {
  const unverifiedEmp = as('emp', 'e@x.com', false);
  const unverifiedAdmin = as('admin', 'a@x.com', false);
  await assertFails(getDocs(collection(unverifiedEmp, 'estoque')));
  await assertFails(move(unverifiedEmp));
  await assertFails(getDocs(collection(unverifiedAdmin, 'users')));
  await assertFails(updateDoc(doc(unverifiedAdmin, 'users/pend'), { role: P.emp }));
  await assertSucceeds(getDoc(doc(unverifiedEmp, 'users/emp')));
});

test('sign-up only as pending, own uid, own email', async () => {
  const me = as('new', 'n@x.com');
  const ok = { nome: 'N', email: 'n@x.com', role: P.pend };
  await assertFails(setDoc(doc(me, 'users/new'), { ...ok, role: P.adm }));
  await assertFails(setDoc(doc(me, 'users/other'), ok));
  await assertFails(setDoc(doc(me, 'users/new'), { ...ok, email: 'forged@x.com' }));
  await assertFails(setDoc(doc(me, 'users/new'), { ...ok, extra: 1 }));
  await assertFails(setDoc(doc(me, 'users/new'), { ...ok, nome: '' }));
  await assertFails(setDoc(doc(me, 'users/new'), { ...ok, nome: 'n'.repeat(201) }));
  await assertSucceeds(getDoc(doc(me, 'users/new')));
  await assertSucceeds(setDoc(doc(me, 'users/new'), ok));
});

test('users read: own yes, others no, admin all', async () => {
  await assertSucceeds(getDoc(doc(pend(), 'users/pend')));
  await assertFails(getDoc(doc(emp(), 'users/pend')));
  const q = (db) => getDocs(collection(db, 'users'));
  await assertSucceeds(q(admin()));
  await assertFails(q(emp()));
});

test('role changes: admin only, role only, not self', async () => {
  await assertSucceeds(updateDoc(doc(admin(), 'users/pend'), { role: P.emp }));
  await assertFails(updateDoc(doc(admin(), 'users/emp'), { nome: 'hack' }));
  await assertFails(updateDoc(doc(admin(), 'users/emp'), { role: 'Root' }));
  await assertFails(updateDoc(doc(admin(), 'users/admin'), { role: P.emp }));
  await assertFails(updateDoc(doc(emp(), 'users/emp'), { role: P.adm }));
  await assertFails(deleteDoc(doc(admin(), 'users/emp')));
});

test('products are created with their first history entry', async () => {
  await assertFails(setDoc(doc(emp(), 'estoque/n'), { nome: 'n', setor: 's', quantidade: 4, ultimaMovimentacao: 'none' }));
  await assertFails(create(emp(), { quantidade: 9 }));
  await assertFails(create(emp(), { custo: -1 }));
  await assertFails(create(emp(), { minimo: 'x' }));
  await assertFails(create(emp(), { extra: 1 }));
  await assertFails(create(emp(), { codigo: '7'.repeat(201) }));
  await assertFails(create(emp(), { nome: '' }, { produtoNome: '' }));
  await assertSucceeds(create(emp()));
});

test('stock moves need a matching history entry', async () => {
  const db = emp();
  await assertFails(updateDoc(doc(db, 'estoque/p1'), { quantidade: 3 }));
  await assertFails(updateDoc(doc(db, 'estoque/p1'), { quantidade: 3, ultimaMovimentacao: 'm0' }));
  await assertFails(setDoc(doc(db, 'movimentacoes/loose'), mov()));
  await assertFails(move(db, { saldo: 4 }));
  await assertFails(move(db, { quantidade: -1 }));
  await assertFails(move(db, { tipo: 'entrada' }));
  await assertFails(move(db, { tipo: 'roubo' }));
  await assertFails(move(db, { usuarioId: 'admin', usuarioNome: 'A' }));
  await assertFails(move(db, { usuarioNome: 'Outro' }));
  await assertFails(move(db, { data: Timestamp.fromDate(new Date(2020, 1, 1)) }));
  await assertFails(move(db, { quantidade: -6, saldo: -1 }, { quantidade: -1 }));
  await assertFails(move(db, {}, { nome: 'y' }));
  await assertSucceeds(move(db));
  await assertSucceeds(move(db, { tipo: 'entrada', quantidade: 7, saldo: 10, motivo: 'Compra' }, { quantidade: 10 }, 'm2'));
});

test('details are editable, the history is not, only admins delete', async () => {
  const db = emp();
  await assertSucceeds(updateDoc(doc(db, 'estoque/p1'), { nome: 'novo', minimo: 3, validade: deleteField() }));
  await assertFails(updateDoc(doc(admin(), 'movimentacoes/m0'), { motivo: 'x' }));
  await assertFails(deleteDoc(doc(admin(), 'movimentacoes/m0')));
  await assertFails(deleteDoc(doc(db, 'estoque/p1')));
  await assertSucceeds(deleteDoc(doc(admin(), 'estoque/p1')));
});

test.after(() => env.cleanup());
