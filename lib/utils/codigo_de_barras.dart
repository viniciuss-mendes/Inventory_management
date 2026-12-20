/// What a label says, from a plain barcode to a GS1 code with validity and
/// batch.
class CodigoLido {
  const CodigoLido(this.texto, {this.gtin = '', this.validade, this.lote});

  /// Reads whatever the camera returned.
  ///
  /// Understands EAN-8, EAN-13, UPC-A, the GTIN-14 of closed boxes, and the two
  /// ways GS1 puts more data in a 2D code: element strings and web links.
  factory CodigoLido.ler(String bruto) {
    final texto = bruto.trim();
    final simples = gtinDe(texto);
    if (simples.isNotEmpty) return CodigoLido(texto, gtin: simples);

    final campos = _lerLink(texto) ?? _lerElementos(texto);
    final gtin = gtinDe(campos?['01'] ?? '');
    if (gtin.isEmpty) return CodigoLido(texto);
    return CodigoLido(
      texto,
      gtin: gtin,
      validade: _lerData(campos!['17'] ?? campos['15'] ?? ''),
      lote: campos['10'],
    );
  }

  final String texto;

  /// The number that identifies the product anywhere in the world, with 13
  /// digits, or 8 for small packages. Empty when the code is not one.
  final String gtin;
  final DateTime? validade;
  final String? lote;

  /// Labels that a shop prints for itself, such as the ones from the scale.
  /// They mean something else in every shop.
  bool get interno => gtin.length == 13 && gtin.startsWith('2');

  /// What is stored with the item.
  String get codigo => gtin.isEmpty ? texto : gtin;

  static Map<String, String>? _lerLink(String texto) {
    final link = Uri.tryParse(texto);
    if (link == null || !link.hasScheme) return null;
    final partes = link.pathSegments;
    final inicio = partes.indexOf('01');
    if (inicio < 0) return null;
    return {
      for (var i = inicio; i + 1 < partes.length; i += 2)
        partes[i]: partes[i + 1],
      ...link.queryParameters,
    };
  }

  /// Fixed sizes of the fields that may come before the ones of interest.
  static const _tamanhos = {
    '01': 14,
    '02': 14,
    '11': 6,
    '13': 6,
    '15': 6,
    '16': 6,
    '17': 6,
  };

  static Map<String, String>? _lerElementos(String texto) {
    var resto = texto.replaceFirst(RegExp(r'^\][A-Za-z]\d'), '');
    final campos = <String, String>{};
    if (resto.startsWith('(')) {
      for (final m in RegExp(r'\((\d{2,4})\)([^(]+)').allMatches(resto)) {
        campos[m[1]!] = m[2]!.trim();
      }
      return campos;
    }
    while (resto.length > 2) {
      if (resto.startsWith('\u001d')) {
        resto = resto.substring(1);
        continue;
      }
      final campo = resto.substring(0, 2);
      resto = resto.substring(2);
      final separador = resto.indexOf('\u001d');
      final tamanho = _tamanhos[campo] ??
          (campo == '10' || campo == '21'
              ? (separador < 0 ? resto.length : separador)
              : null);
      if (tamanho == null || tamanho > resto.length) break;
      campos[campo] = resto.substring(0, tamanho);
      resto = resto.substring(tamanho);
    }
    return campos;
  }

  /// `AAMMDD`, where day zero stands for the last day of the month.
  static DateTime? _lerData(String texto) {
    if (!RegExp(r'^\d{6}$').hasMatch(texto)) return null;
    final [ano, mes, dia] = [
      for (var i = 0; i < 6; i += 2) int.parse(texto.substring(i, i + 2)),
    ];
    if (mes < 1 || mes > 12 || dia > 31) return null;
    return dia == 0
        ? DateTime(2000 + ano, mes + 1, 0)
        : DateTime(2000 + ano, mes, dia);
  }
}

final _numerico = RegExp(r'^\d+$');

/// The 13 digit (or 8 digit) form of a barcode, or empty when [codigo] is not a
/// valid one. A closed box gives the code of the unit inside it.
String gtinDe(String codigo) {
  if (!_numerico.hasMatch(codigo)) return '';
  if (!const {8, 12, 13, 14}.contains(codigo.length)) return '';
  final corpo = codigo.substring(0, codigo.length - 1);
  if (digitoVerificador(corpo) != codigo.substring(codigo.length - 1)) {
    return '';
  }
  // Only zeros pass the check, but identify nothing.
  if (int.parse(corpo) == 0) return '';
  return switch (codigo.length) {
    12 => '0$codigo',
    14 => corpo.substring(1) + digitoVerificador(corpo.substring(1)),
    _ => codigo,
  };
}

/// Last digit of a barcode: weights 3 and 1 from right to left.
String digitoVerificador(String corpo) {
  var soma = 0;
  for (var i = 0; i < corpo.length; i++) {
    final peso = (corpo.length - i).isOdd ? 3 : 1;
    soma += int.parse(corpo[i]) * peso;
  }
  return '${(10 - soma % 10) % 10}';
}

/// Whether two codes stand for the same product, however they were typed.
bool mesmoCodigo(String a, String b) {
  if (a.isEmpty || b.isEmpty) return false;
  if (a == b) return true;
  final gtin = CodigoLido.ler(a).gtin;
  return gtin.isNotEmpty && gtin == CodigoLido.ler(b).gtin;
}
