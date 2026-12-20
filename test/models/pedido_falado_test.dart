import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/pedido_falado.dart';

void main() {
  const frases = {
    'duas caixas de leite e um quilo de arroz': ['2 cx Leite', '1 kg Arroz'],
    'Comprei meia dúzia de ovos, três detergentes e pão de forma': [
      '6 - Ovos',
      '3 - Detergentes',
      '1 - Pão de forma',
    ],
    // Speech often comes without any punctuation.
    'duas bananas três maçãs um pacote de café': [
      '2 - Bananas',
      '3 - Maçãs',
      '1 pct Café',
    ],
    'meio quilo de queijo': ['500 g Queijo'],
    'um quilo e meio de carne moída e uma couve': [
      '1500 g Carne moída',
      '1 - Couve',
    ],
    'arroz cinco quilos feijão dois quilos': ['5 kg Arroz', '2 kg Feijão'],
    'arroz dois quilos de feijão': ['1 - Arroz', '2 kg Feijão'],
    'dois refrigerantes de 2 litros': ['2 - Refrigerantes de 2 litros'],
    'vinte e cinco laranjas e 1,5 litro de leite': [
      '25 - Laranjas',
      '1500 ml Leite',
    ],
    'cento e vinte copos': ['120 - Copos'],
    'duas mil folhas': ['2000 - Folhas'],
    'duas dúzias de ovos': ['24 - Ovos'],
    'meia calça': ['1 - Meia calça'],
    'três latas de milho e 300 g de presunto': [
      '3 un Milho',
      '300 g Presunto',
    ],
    '': <String>[],
    'quero, por favor': <String>[],
    'dois': <String>[],
  };
  for (final MapEntry(key: frase, value: itens) in frases.entries) {
    test('"$frase"', () {
      expect([for (final i in interpretarPedido(frase)) '$i'], itens);
    });
  }
}
