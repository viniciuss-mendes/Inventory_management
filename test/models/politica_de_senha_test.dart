import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/politica_de_senha.dart';

void main() {
  Set<RequisitoDeSenha> falta(
    String senha, [
    List<String> pessoais = const [],
  ]) =>
      RequisitoDeSenha.values
          .toSet()
          .difference(PoliticaDeSenha.atendidos(senha, pessoais: pessoais));

  test('each rule is reported on its own', () {
    expect(falta('Girafa#Azul42'), isEmpty);
    expect(falta('Gira#Az42'), {RequisitoDeSenha.tamanho});
    expect(falta('girafa#azul42'), {RequisitoDeSenha.maiuscula});
    expect(falta('GIRAFA#AZUL42'), {RequisitoDeSenha.minuscula});
    expect(falta('Girafa#AzulX'), {RequisitoDeSenha.numero});
    expect(falta('GirafaAzul42'), {RequisitoDeSenha.simbolo});
    expect(falta(''), RequisitoDeSenha.values.toSet());
  });

  test('common passwords are refused even in disguise', () {
    for (final senha in [
      'Senha@12345',
      'S3nh@2024!!',
      'P@ssw0rd2024',
      'Qwerty!2345',
      'Flamengo#10',
      'Aa1!Aa1!Aa1!',
    ]) {
      expect(falta(senha), {RequisitoDeSenha.imprevisivel}, reason: senha);
    }
  });

  test('refuses the name and the email of the person', () {
    const pessoais = ['Marina Costa', 'mari.costa@example.com'];
    expect(
      falta('M@rina#Verde88', pessoais),
      {RequisitoDeSenha.imprevisivel},
    );
    expect(falta('Girafa#Azul42', pessoais), isEmpty);
  });

  test('longer passwords are stronger', () {
    final curta = PoliticaDeSenha.forca('Girafa#Az4');
    final longa = PoliticaDeSenha.forca('Girafa#Azul42Praia');
    expect(curta, lessThan(longa));
    expect(longa, 1);
    expect(PoliticaDeSenha.forca(''), 0);
  });
}
