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
  const de = 'áàâãäāéèêëēíìîïīóòôõöōúùûüūçñ';
  const para = 'aaaaaaeeeeeiiiiioooooouuuuucn';
  return texto.toLowerCase().split('').map((c) {
    final i = de.indexOf(c);
    return i < 0 ? c : para[i];
  }).join();
}

/// [texto] normalized, with only letters and digits between single spaces.
String emPalavras(String texto) =>
    normalizar(texto).replaceAll(_naoPalavra, ' ').trim();

final _naoPalavra = RegExp('[^a-z0-9]+');

/// Makes "Bananas", "banana" and "BANANA" equal. Good enough to compare names,
/// not to show them.
String semPlural(String texto) => emPalavras(texto).split(' ').map((p) {
      if (p.length < 4 || !p.endsWith('s')) return p;
      if (p.endsWith('oes') || p.endsWith('aes')) {
        return '${p.substring(0, p.length - 3)}ao';
      }
      if (p.endsWith('ns')) return '${p.substring(0, p.length - 2)}m';
      if (p.endsWith('ais')) return '${p.substring(0, p.length - 2)}l';
      if (p.endsWith('res') || p.endsWith('zes')) {
        return p.substring(0, p.length - 2);
      }
      return p.substring(0, p.length - 1);
    }).join(' ');

/// Whether one letter was changed, added or left out between [a] and [b].
bool diferemEmUmaLetra(String a, String b) {
  if (a == b || (a.length - b.length).abs() > 1) return false;
  var inicio = 0;
  while (inicio < a.length && inicio < b.length && a[inicio] == b[inicio]) {
    inicio++;
  }
  final pulaA = a.length >= b.length ? 1 : 0;
  final pulaB = b.length >= a.length ? 1 : 0;
  return a.substring(inicio + pulaA) == b.substring(inicio + pulaB);
}
