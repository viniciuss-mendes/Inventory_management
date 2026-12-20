import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/utils/csv.dart';
import 'package:inventory_management/utils/formatos.dart';
import 'package:inventory_management/utils/valores.dart';

void main() {
  test('lerValor reads Brazilian and plain prices', () {
    expect(lerValor('12,50'), 12.5);
    expect(lerValor('12.5'), 12.5);
    expect(lerValor('1.500'), 1500);
    expect(lerValor(' 1.234,50 '), 1234.5);
    expect(lerValor('-1'), isNull);
    expect(lerValor('abc'), isNull);
    expect(lerValor('NaN'), isNull);
  });

  test('normalizar drops case and accents', () {
    expect(normalizar('Feijão PRETO'), 'feijao preto');
  });

  test('formatarDia names recent days', () {
    final agora = DateTime(2026, 3, 10, 8);
    expect(formatarDia(DateTime(2026, 3, 10, 1), agora), 'Hoje');
    expect(formatarDia(DateTime(2026, 3, 9, 23), agora), 'Ontem');
    expect(formatarDia(DateTime(2026, 3, 1), agora), '01/03/2026');
  });

  test('the CSV escapes quotes and neutralizes formulas', () {
    final csv = gerarCsvDeProdutos([
      Produto(
        nome: 'Cabo "USB"; 2m',
        quantidade: 3,
        setor: '=1+1',
        custo: 9.9,
        validade: DateTime(2026, 5, 1),
      ),
    ]);

    final linha = csv.split('\r\n')[1];
    expect(
      linha,
      '"Cabo ""USB""; 2m";"";"\'=1+1";;3;0;9,90;29,70;;01/05/2026',
    );
  });

  test('a misread word differs by one letter', () {
    for (final (a, b, esperado) in [
      ('bauducca', 'bauducco', true),
      ('mlho', 'milho', true),
      ('milhos', 'milho', true),
      ('milho', 'milho', false),
      ('milho', 'molha', false),
      ('milho', 'mil', false),
    ]) {
      expect(diferemEmUmaLetra(a, b), esperado, reason: '$a/$b');
      expect(diferemEmUmaLetra(b, a), esperado, reason: '$b/$a');
    }
  });
}
