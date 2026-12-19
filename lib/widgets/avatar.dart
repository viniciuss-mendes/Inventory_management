import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../theme/app_theme.dart';

/// Circle with the initials of a user.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.usuario, this.raio = 22});

  final AppUser usuario;
  final double raio;

  String get _iniciais {
    final partes = usuario.name.trim().split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (partes.isEmpty) return '?';
    final letras = partes.length == 1
        ? partes.first.characters.first
        : partes.first.characters.first + partes.last.characters.first;
    return letras.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: raio,
        backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
        foregroundColor: AppColors.texto,
        child: Text(
          _iniciais,
          style: TextStyle(fontSize: raio * 0.7, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
