import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/espaco.dart';
import 'package:inventory_management/repositories/espaco_repository.dart';
import 'package:inventory_management/utils/convites.dart';

import '../helpers/fakes.dart';

void main() {
  final agora = DateTime.now();

  Convite convite(String email, {Duration resta = const Duration(days: 1)}) =>
      Convite(
        id: email,
        espacoId: 'e1',
        espacoNome: 'Casa da Ana',
        tipo: TipoDeEspaco.casa,
        email: email,
        papel: Papel.participante,
        autorNome: 'Ana Lima',
        expiraEm: agora.add(resta),
      );

  test('people come sorted by role, then by name', () {
    final espaco = Espaco.fromMap('e1', {
      'nome': 'Casa',
      'tipo': 'casa',
      'dono': 'd',
      'admins': ['a'],
      'membros': {
        'z': {'nome': 'Zeca', 'email': 'z@example.com'},
        'b': {'nome': 'Bia', 'email': 'b@example.com'},
        'a': {'nome': 'Vera', 'email': 'v@example.com'},
        'd': {'nome': 'Xico', 'email': 'x@example.com'},
      },
    });

    expect(espaco.membros.map((m) => m.nome), ['Xico', 'Vera', 'Bia', 'Zeca']);
    expect(espaco.membros.map((m) => m.papel.podeGerir), [
      true,
      true,
      false,
      false,
    ]);
  });

  test('unknown roles get the fewest privileges', () {
    expect(Papel.fromValor('root'), Papel.participante);
    expect(Papel.fromValor(null), Papel.participante);
  });

  test('an invitation ends at its deadline', () {
    final c = convite('bia@example.com');
    expect(c.expirou(c.expiraEm.subtract(const Duration(seconds: 1))), isFalse);
    expect(c.expirou(c.expiraEm), isTrue);
  });

  test('open invitations count towards the limit, expired ones do not', () {
    List<Convite> abertos(Duration resta) => [
          for (var i = 0; i < Espaco.limiteDeMembros; i++)
            convite('p$i@example.com', resta: resta),
        ];

    expect(
      () => conferirConvite(
        casa,
        'novo@example.com',
        abertos(const Duration(days: 1)),
      ),
      throwsA(isA<ConviteException>()),
    );
    conferirConvite(casa, 'p1@example.com', abertos(-const Duration(days: 1)));
  });

  test('the message says which email to use and where to go', () {
    final (:assunto, :texto) = mensagemDeConvite(convite('bia@example.com'));

    expect(assunto, 'Ana Lima convidou você para Casa da Ana');
    expect(texto, contains('bia@example.com'));
    expect(texto, contains(enderecoDoConvite));
  });
}
