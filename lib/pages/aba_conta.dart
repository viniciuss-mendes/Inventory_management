import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../repositories/auth_repository.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/estados.dart';
import '../widgets/layout.dart';

/// Profile, team, export and sign out.
class AbaConta extends StatelessWidget {
  const AbaConta({
    super.key,
    required this.usuario,
    required this.aoVerEquipe,
    required this.aoExportar,
  });

  final AppUser usuario;

  /// Null when the user cannot manage the team.
  final VoidCallback? aoVerEquipe;
  final VoidCallback aoExportar;

  Future<void> _trocarSenha(BuildContext context) async {
    try {
      await Services.read(context).auth.sendPasswordReset(usuario.email);
      if (context.mounted) {
        mostrarAviso(context, 'Enviamos um link para ${usuario.email}');
      }
    } on AuthException catch (e) {
      if (context.mounted) mostrarAviso(context, e.failure.mensagem);
    }
  }

  Future<void> _sair(BuildContext context) async {
    final auth = Services.read(context).auth;
    final ok = await confirmar(
      context,
      titulo: 'Sair da conta?',
      mensagem: 'Você vai precisar entrar de novo neste aparelho.',
      acao: 'Sair',
    );
    if (ok) await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Conta')),
      body: ListaCentralizada(
        topo: 4,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Avatar(usuario: usuario, raio: 28),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          usuario.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          usuario.email,
                          style: const TextStyle(color: AppColors.textoSuave),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          usuario.role.label,
                          style: const TextStyle(color: AppColors.destaque),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                if (aoVerEquipe != null) ...[
                  ListTile(
                    leading: const Icon(Icons.groups_outlined),
                    title: const Text('Equipe'),
                    subtitle: const Text('Aprovar pessoas e definir funções'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: aoVerEquipe,
                  ),
                  const Divider(),
                ],
                ListTile(
                  leading: const Icon(Icons.ios_share),
                  title: const Text('Exportar estoque'),
                  subtitle: const Text('Planilha CSV, abre no Excel'),
                  onTap: aoExportar,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.lock_reset),
                  title: const Text('Trocar senha'),
                  subtitle: const Text('Receba um link por e-mail'),
                  onTap: () => _trocarSenha(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _sair(context),
            icon: const Icon(Icons.logout),
            label: const Text('Sair'),
          ),
        ],
      ),
    );
  }
}
