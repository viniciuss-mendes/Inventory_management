import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/espaco.dart';
import 'package:inventory_management/models/item_da_lista.dart';
import 'package:inventory_management/repositories/espaco_repository.dart';
import 'package:inventory_management/repositories/lista_repository.dart';

import '../helpers/fakes.dart';

Matcher _falha(FalhaDeConvite falha) => throwsA(
      isA<ConviteException>().having((e) => e.falha, 'falha', falha),
    );

/// The same expectations for Firestore and for the in-memory stand-ins.
void main() {
  final espacosEm = <String, EspacoRepository Function()>{
    'Firestore': () =>
        FirestoreEspacoRepository(firestore: FakeFirebaseFirestore()),
    'memory': InMemoryEspacoRepository.new,
  };

  for (final MapEntry(key: nome, value: criar) in espacosEm.entries) {
    group('spaces in $nome', () {
      late EspacoRepository espacos;
      setUp(() => espacos = criar());

      Future<Espaco> abrir([String uid = 'u1']) async {
        await pumpEventQueue();
        return (await espacos.watchDe(uid).first).first;
      }

      Future<Espaco> novo([String nome = 'Casa']) async {
        await espacos.criar(nome: nome, tipo: TipoDeEspaco.casa, dono: ana);
        return abrir();
      }

      Future<Convite> convidar(
        Espaco espaco, {
        String email = 'bia@example.com',
        Papel papel = Papel.participante,
      }) async {
        final convite = await espacos.convidar(
          espaco: espaco,
          email: email,
          papel: papel,
          autor: ana,
        );
        await pumpEventQueue();
        return convite;
      }

      test('whoever creates a space owns it', () async {
        final espaco = await novo();

        expect(espaco.nome, 'Casa');
        expect(espaco.tipo, TipoDeEspaco.casa);
        expect(espaco.membros.single.papel, Papel.dono);
        expect(espaco.membros.single.email, 'ana@example.com');
      });

      test('spaces come in alphabetical order, only to their people', () async {
        await novo('Padaria');
        await novo('Casa');

        final meus = await espacos.watchDe('u1').first;
        expect(meus.map((e) => e.nome), ['Casa', 'Padaria']);
        expect(
          espacos.watchDe('u2'),
          emits(anyOf(isEmpty, isA<List<Espaco>>())),
        );
      });

      test('renames a space', () async {
        await espacos.renomear(await novo(), 'Sítio');
        expect((await abrir()).nome, 'Sítio');
      });

      test('an accepted invitation opens the space with its role', () async {
        final espaco = await novo();
        final convite = await convidar(
          espaco,
          email: ' Bia@Example.com ',
          papel: Papel.administrador,
        );
        expect(convite.email, 'bia@example.com');
        expect(
          (await espacos.watchConvitesPara('BIA@example.com').first).single.id,
          convite.id,
        );

        await espacos.aceitar(convite, bia);

        final aberto = await abrir('u2');
        expect(aberto.membro('u2')?.papel, Papel.administrador);
        expect(await espacos.watchConvites(espaco.id).first, isEmpty);
      });

      test('an invitation can be cancelled', () async {
        final espaco = await novo();
        await espacos.descartar(await convidar(espaco));
        await pumpEventQueue();

        expect(await espacos.watchConvites(espaco.id).first, isEmpty);
      });

      test('does not invite the same person twice, nor a member', () async {
        final espaco = await novo();
        await convidar(espaco);

        await expectLater(
          convidar(espaco, email: 'BIA@example.com'),
          _falha(FalhaDeConvite.jaConvidado),
        );
        await expectLater(
          convidar(espaco, email: 'ana@example.com'),
          _falha(FalhaDeConvite.jaParticipa),
        );
      });

      test('changes roles and removes people', () async {
        await espacos.aceitar(await convidar(await novo()), bia);

        await espacos.mudarPapel(await abrir(), 'u2', Papel.administrador);
        expect((await abrir()).membro('u2')?.papel, Papel.administrador);
        await espacos.mudarPapel(await abrir(), 'u2', Papel.participante);
        expect((await abrir()).membro('u2')?.papel, Papel.participante);

        await espacos.remover(await abrir(), 'u2');
        expect((await abrir()).membros.single.id, 'u1');
      });
    });
  }

  final listasEm = <String, ListaRepository Function()>{
    'Firestore': () =>
        FirestoreListaRepository('e1', firestore: FakeFirebaseFirestore()),
    'memory': InMemoryListaRepository.new,
  };

  for (final MapEntry(key: nome, value: criar) in listasEm.entries) {
    test('the shopping list in $nome adds, ticks and removes', () async {
      final lista = criar();
      Future<List<ItemDaLista>> ler() async {
        await pumpEventQueue();
        return lista.watch().first;
      }

      await lista.adicionar(
        const [
          ItemDaLista(id: '', nome: 'Pão', quantidade: 2),
          ItemDaLista(id: '', nome: 'Leite', produtoId: 'p1'),
        ],
        autor: ana,
      );
      final itens = await ler();
      expect(itens.map((i) => i.nome), unorderedEquals(['Pão', 'Leite']));
      expect(itens.map((i) => i.autorNome).toSet(), {'Ana Lima'});
      final pao = itens.firstWhere((i) => i.nome == 'Pão');
      expect((pao.quantidade, pao.produtoId, pao.comprado), (2, null, false));

      await lista.marcar(pao.id, comprado: true);
      expect((await ler()).where((i) => i.comprado).single.nome, 'Pão');

      await lista.remover(pao.id);
      expect((await ler()).single.produtoId, 'p1');
    });
  }
}
