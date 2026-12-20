import 'espaco.dart';
import 'movimentacao.dart';

/// The words of each kind of space: a family uses what is in the pantry, a
/// shop sells what is in stock.
class Vocabulario {
  const Vocabulario._({
    required this.itens,
    required this.setor,
    required this.setores,
    required this.resumo,
    required this.emEstoque,
    required this.entrada,
    required this.saida,
    required this.saidaRapida,
    required this.consumo,
    required this.motivosDeEntrada,
    required this.motivosDeSaida,
    required this.compras,
    required this.pessoas,
  });

  factory Vocabulario.de(TipoDeEspaco tipo) => switch (tipo) {
        TipoDeEspaco.casa => _casa,
        TipoDeEspaco.negocio => _negocio,
      };

  /// Plural title of the list of products.
  final String itens;

  /// Name of the field that says where an item is kept.
  final String setor;

  /// Offered while there are none yet.
  final List<String> setores;

  /// Title of the summary on the first tab.
  final String resumo;
  final String emEstoque;

  /// Buttons that add and take units.
  final String entrada;
  final String saida;

  /// Reason recorded when one unit is taken straight from the list.
  final String saidaRapida;

  /// What left because someone needed it.
  final String consumo;
  final List<String> motivosDeEntrada;
  final List<String> motivosDeSaida;
  final String compras;
  final String pessoas;

  String acao(TipoMovimentacao tipo) => switch (tipo) {
        TipoMovimentacao.entrada => entrada,
        TipoMovimentacao.saida => saida,
        TipoMovimentacao.ajuste => tipo.label,
      };

  List<String> motivos(TipoMovimentacao tipo) => switch (tipo) {
        TipoMovimentacao.entrada => motivosDeEntrada,
        TipoMovimentacao.saida => motivosDeSaida,
        TipoMovimentacao.ajuste => const [
            'Contagem periódica',
            'Correção de erro',
          ],
      };

  static const _casa = Vocabulario._(
    itens: 'Itens',
    setor: 'Lugar',
    setores: ['Despensa', 'Geladeira', 'Freezer', 'Banheiro', 'Lavanderia'],
    resumo: 'Na sua casa',
    emEstoque: 'Em casa',
    entrada: 'Guardar',
    saida: 'Usar',
    saidaRapida: 'Consumo',
    consumo: 'Consumo',
    motivosDeEntrada: ['Compra', 'Presente', 'Feito em casa', 'Outro'],
    motivosDeSaida: ['Consumo', 'Estragou', 'Vencimento', 'Doação', 'Outro'],
    compras: 'Lista da casa',
    pessoas: 'Família',
  );

  static const _negocio = Vocabulario._(
    itens: 'Produtos',
    setor: 'Setor',
    setores: ['Mercearia', 'Bebidas', 'Limpeza', 'Escritório', 'Manutenção'],
    resumo: 'No seu estoque',
    emEstoque: 'Em estoque',
    entrada: 'Entrada',
    saida: 'Saída',
    saidaRapida: 'Venda',
    consumo: 'Saídas',
    motivosDeEntrada: [
      'Compra',
      'Devolução de cliente',
      'Transferência',
      'Outro',
    ],
    motivosDeSaida: [
      'Venda',
      'Uso interno',
      'Perda ou avaria',
      'Vencimento',
      'Transferência',
      'Outro',
    ],
    compras: 'Lista de compras',
    pessoas: 'Equipe',
  );
}
