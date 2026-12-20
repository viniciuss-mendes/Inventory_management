/// How an item is counted. Quantities are whole numbers, so a bag that is used
/// little by little is better counted in grams than in kilos.
enum Unidade {
  un('un', 'Unidade'),
  pacote('pct', 'Pacote'),
  caixa('cx', 'Caixa'),
  kg('kg', 'Quilo'),
  g('g', 'Grama'),
  litro('L', 'Litro'),
  ml('ml', 'Mililitro');

  const Unidade(this.sigla, this.label);

  /// Shown after quantities and stored in Firestore.
  final String sigla;
  final String label;

  static Unidade fromSigla(String? sigla) =>
      values.firstWhere((u) => u.sigla == sigla, orElse: () => un);
}
