import 'package:material_ui/material_ui.dart';

import '../models/espaco.dart';
import '../theme/app_theme.dart';

/// Circle with the initials of a person.
class Avatar extends StatelessWidget {
  const Avatar(this.nome, {super.key, this.raio = 22});

  final String nome;
  final double raio;

  static const _fundos = [
    Color(0xFFFFCB3D),
    Color(0xFF9FE0C0),
    Color(0xFFFFB199),
    Color(0xFFBFD4FF),
    Color(0xFFE9C6F2),
  ];

  String get _iniciais {
    final partes = nome.trim().split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (partes.isEmpty) return '?';
    final letras = partes.length == 1
        ? partes.first.characters.first
        : partes.first.characters.first + partes.last.characters.first;
    return letras.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final soma = nome.codeUnits.fold(0, (s, c) => s + c);
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: raio,
        backgroundColor: _fundos[soma % _fundos.length],
        foregroundColor: const Color(0xFF12201A),
        child: Text(
          _iniciais,
          textScaler: TextScaler.noScaling,
          style: TextStyle(fontSize: raio * 0.72, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// The people of a space, overlapping each other.
class PilhaDeAvatares extends StatelessWidget {
  const PilhaDeAvatares(this.membros, {super.key, this.raio = 15});

  final List<Membro> membros;
  final double raio;

  static const _visiveis = 3;

  @override
  Widget build(BuildContext context) {
    final mostrados = membros.take(_visiveis).toList();
    final passo = raio * 1.35;
    return SizedBox(
      width: passo * (mostrados.length - 1) + raio * 2 + 4,
      height: raio * 2 + 4,
      child: Stack(
        children: [
          for (final (i, m) in mostrados.indexed)
            Positioned(
              left: i * passo,
              child: CircleAvatar(
                radius: raio + 2,
                backgroundColor: context.cores.superficie,
                child: Avatar(m.nome, raio: raio),
              ),
            ),
        ],
      ),
    );
  }
}
