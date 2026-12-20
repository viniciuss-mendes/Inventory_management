import '../utils/valores.dart';

/// A condition that a new password has to meet.
enum RequisitoDeSenha {
  tamanho('10 caracteres ou mais'),
  maiuscula('Uma letra maiúscula'),
  minuscula('Uma letra minúscula'),
  numero('Um número'),
  simbolo('Um símbolo, como ! @ # ?'),
  imprevisivel('Sem senhas comuns, seu nome ou e-mail');

  const RequisitoDeSenha(this.label);

  final String label;
}

/// Rules for new passwords. Existing accounts keep signing in with the
/// password they have.
abstract final class PoliticaDeSenha {
  static const tamanhoMinimo = 10;

  /// What most people try first, once digits and symbols are taken out.
  static const _comuns = {
    'senha', 'minhasenha', 'senhaforte', 'mudar', 'password', 'passw', //
    'qwerty', 'qwertyuiop', 'asdfgh', 'abc', 'abcd', 'abcdef', 'admin',
    'administrador', 'iloveyou', 'teamo', 'welcome', 'bemvindo', 'brasil',
    'flamengo', 'corinthians', 'palmeiras', 'saopaulo', 'santos', 'vasco',
    'cruzeiro', 'gremio', 'deus', 'jesus', 'familia', 'teste', 'login',
    'usuario', 'letmein', 'dragon', 'monkey', 'prateleira',
  };

  /// What [senha] already meets. [pessoais] are words an attacker would guess,
  /// such as the name and the email.
  static Set<RequisitoDeSenha> atendidos(
    String senha, {
    Iterable<String> pessoais = const [],
  }) {
    return {
      if (senha.length >= tamanhoMinimo) RequisitoDeSenha.tamanho,
      if (RegExp('[A-Z]').hasMatch(senha)) RequisitoDeSenha.maiuscula,
      if (RegExp('[a-z]').hasMatch(senha)) RequisitoDeSenha.minuscula,
      if (RegExp('[0-9]').hasMatch(senha)) RequisitoDeSenha.numero,
      if (RegExp(r'''[\^$*.\[\]{}()?"!@#%&/\\,><':;|_~+=\-`]''')
          .hasMatch(senha))
        RequisitoDeSenha.simbolo,
      if (senha.isNotEmpty && _imprevisivel(senha, pessoais))
        RequisitoDeSenha.imprevisivel,
    };
  }

  static bool aceita(String senha, {Iterable<String> pessoais = const []}) =>
      atendidos(senha, pessoais: pessoais).length ==
      RequisitoDeSenha.values.length;

  /// From 0 to 1. Length counts as much as variety: past the minimum, every
  /// character makes it stronger.
  static double forca(String senha, {Iterable<String> pessoais = const []}) {
    final cumpridos = atendidos(senha, pessoais: pessoais).length /
        RequisitoDeSenha.values.length;
    final folga = ((senha.length - tamanhoMinimo) / 6).clamp(0.0, 1.0);
    return cumpridos * (0.7 + 0.3 * folga);
  }

  static bool _imprevisivel(String senha, Iterable<String> pessoais) {
    final texto = _semDisfarce(senha);
    final letras = texto.replaceAll(RegExp('[^a-z]'), '');
    // A symbol may stand for a letter or just separate the word from a number.
    final soLetras = normalizar(senha).replaceAll(RegExp('[^a-z]'), '');
    if (_comuns.contains(letras) || _comuns.contains(soLetras)) return false;
    // The same character over and over, or a run of the keyboard.
    if (senha.split('').toSet().length < 5) return false;
    if (letras.isEmpty && '01234567890'.contains(senha)) return false;
    return !pessoais
        .expand((p) => normalizar(p).split(RegExp('[^a-z0-9]+')))
        .where((p) => p.length >= 4)
        .any(texto.contains);
  }

  /// Undoes the usual swaps, such as "S3nh@" for "senha".
  static String _semDisfarce(String senha) {
    const trocas = {'0': 'o', '1': 'i', '3': 'e', '4': 'a', '5': 's', '7': 't'};
    return normalizar(senha)
        .replaceAll('@', 'a')
        .replaceAll(r'$', 's')
        .replaceAllMapped(
          // Digits at the end are a number, not a disguise.
          RegExp(r'[013457](?=.*[a-z])'),
          (m) => trocas[m[0]]!,
        );
  }
}
