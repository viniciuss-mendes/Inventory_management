import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/entrada.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/models/unidade.dart';

void main() {
  final validade = DateTime(2030, 5);
  Produto produto(String nome, {String codigo = '', DateTime? validade}) =>
      Produto(
        id: '$nome$codigo$validade',
        nome: nome,
        quantidade: 1,
        setor: 'Despensa',
        codigo: codigo,
        validade: validade,
      );

  test('the same barcode or name is the same item', () {
    final arroz = produto('Arroz', codigo: '7891000100103');
    final bananas = produto('Bananas');
    final itens = [arroz, bananas];
    expect(
      existentePara(itens, nome: 'Outro nome', codigo: '7891000100103'),
      arroz,
    );
    expect(existentePara(itens, nome: 'banana'), bananas);
    expect(existentePara(itens, nome: 'arroz', codigo: '78905498'), isNull);
    expect(existentePara(itens, nome: 'Feijão'), isNull);
  });

  test('another expiry date is another batch', () {
    final leite = produto('Leite', codigo: 'L1', validade: validade);
    Produto? buscar(DateTime? data) => existentePara(
          [leite],
          nome: 'Leite',
          codigo: 'L1',
          validade: data,
        );
    expect(buscar(null), leite);
    expect(buscar(validade), leite);
    expect(buscar(DateTime(2031)), isNull);
  });

  test('a short name stands for the only item that starts with it', () {
    final integral = produto('Leite integral 1 L');
    final po = produto('Leite em pó');
    expect(parecidoCom([integral], 'leite'), integral);
    expect(parecidoCom([integral, po], 'leite'), isNull);
    expect(parecidoCom([integral], 'lei'), isNull);
  });

  test('converts between units that measure the same thing', () {
    expect(converterQuantidade(2, Unidade.kg, Unidade.g), 2000);
    expect(converterQuantidade(1500, Unidade.ml, Unidade.litro), isNull);
    expect(converterQuantidade(3000, Unidade.g, Unidade.kg), 3);
    expect(converterQuantidade(2, Unidade.caixa, Unidade.un), 2);
    expect(converterQuantidade(1, Unidade.kg, Unidade.un), isNull);
  });
}
