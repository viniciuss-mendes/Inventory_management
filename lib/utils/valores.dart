final _milhares = RegExp(r'^\d{1,3}(\.\d{3})+$');

/// Reads a price typed the Brazilian way ("1.234,50" or "1.500") or with a
/// decimal dot ("12.5"). Returns null when it is not a valid price.
double? lerValor(String texto) {
  var limpo = texto.trim();
  if (limpo.contains(',') || _milhares.hasMatch(limpo)) {
    limpo = limpo.replaceAll('.', '').replaceAll(',', '.');
  }
  final valor = double.tryParse(limpo);
  return valor == null || !valor.isFinite || valor < 0 ? null : valor;
}

/// Lowercase without accents, so "feijao" finds "Feijão".
String normalizar(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  return texto.toLowerCase().split('').map((c) {
    final i = de.indexOf(c);
    return i < 0 ? c : para[i];
  }).join();
}
