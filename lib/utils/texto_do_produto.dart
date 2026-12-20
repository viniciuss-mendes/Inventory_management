/// Tidies up texts typed by many people, each in a different way.
library;

final _espacos = RegExp(r'\s+');
const _minusculas = {
  'a', 'ao', 'à', 'com', 'da', 'de', 'do', 'das', 'dos', 'e', 'em', 'na', //
  'no', 'o', 'para', 'por', 'sem', 'sabor', 'tipo',
};

String _limpar(String texto) => texto
    .replaceAll('&quot;', '"')
    .replaceAll('&amp;', '&')
    .replaceAll(_espacos, ' ')
    .trim();

/// "BISCOITO DE POLVILHO" and "biscoito De polvilho" become "Biscoito de
/// polvilho". Names with mixed case, such as "Leite Moça", are kept.
String limparNome(String nome) {
  final limpo = _limpar(nome);
  if (limpo.isEmpty) return '';
  final letras = limpo.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
  final base = letras == letras.toUpperCase() && letras.length > 4
      ? limpo.toLowerCase()
      : limpo
          .split(' ')
          .map(
            (p) => _minusculas.contains(p.toLowerCase()) ? p.toLowerCase() : p,
          )
          .join(' ');
  final curto = base.length > 80 ? '${base.substring(0, 79).trim()}…' : base;
  return curto[0].toUpperCase() + curto.substring(1);
}

/// The first of the brands, with a capital letter in each word.
String limparMarca(String marcas) {
  final marca = _limpar(marcas.split(',').first);
  if (marca.isEmpty || marca.length > 30) return '';
  if (marca != marca.toLowerCase() &&
      (marca != marca.toUpperCase() || marca.length <= 4)) {
    return marca;
  }
  return marca
      .toLowerCase()
      .split(' ')
      .map((p) => p.isEmpty ? p : p[0].toUpperCase() + p.substring(1))
      .join(' ');
}

final _medida = RegExp(
  r'(\d+(?:[.,]\d+)?)\s*(kg|quilos?|mg|gramas?|grs?|g|ml|litros?|lts?|l|cl|un|unidades?)\b',
  caseSensitive: false,
);

/// "395G", "395 gramas" and "395g e" become "395 g". Empty when it is not clear.
String limparMedida(String texto) {
  final partes = _medida.firstMatch(texto);
  if (partes == null) return '';
  final valor = double.parse(partes[1]!.replaceAll(',', '.'));
  if (valor <= 0) return '';
  final sigla = partes[2]!.toLowerCase();
  final unidade = switch (sigla) {
    'kg' => 'kg',
    'mg' => 'mg',
    'ml' => 'ml',
    'cl' => 'cl',
    _ when sigla.startsWith('q') => 'kg',
    _ when sigla.startsWith('g') => 'g',
    _ when sigla.startsWith('l') => 'L',
    _ => 'un',
  };
  final numero = valor == valor.roundToDouble()
      ? valor.toStringAsFixed(0)
      : valor.toString().replaceAll('.', ',');
  return '$numero $unidade';
}

/// Takes the size of the package out of the end of a name: "Nutella 350g" gives
/// "Nutella" and "350 g".
(String nome, String medida) separarMedida(String nome) {
  final limpo = _limpar(nome);
  final partes = _medidaNoFim.firstMatch(limpo);
  if (partes == null) return (limparNome(limpo), '');
  return (
    limparNome(limpo.substring(0, partes.start)),
    limparMedida(partes[0]!),
  );
}

final _medidaNoFim = RegExp(
  r'[\s,(-]+(?:de\s+)?\d+(?:[.,]\d+)?\s*(?:kg|g|gr|grs|gramas|ml|l|lt|litros?)[.)]?$',
  caseSensitive: false,
);
