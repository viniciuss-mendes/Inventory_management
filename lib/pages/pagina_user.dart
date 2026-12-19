import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/estados.dart';
import '../widgets/itens.dart';
import '../widgets/layout_autenticacao.dart' show RotuloOuProgresso;

/// Shows a user and lets an administrator change their role.
class PaginaUser extends StatefulWidget {
  const PaginaUser({super.key, required this.userId});

  final String userId;

  @override
  State<PaginaUser> createState() => _PaginaUserState();
}

class _PaginaUserState extends State<PaginaUser> {
  late final Stream<AppUser?> _user;
  UserRole? _roleEscolhido;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _user = Services.read(context).users.watchById(widget.userId);
  }

  Future<void> _salvar(AppUser user, UserRole role) async {
    if (_salvando) return;
    if (role == UserRole.admin) {
      final ok = await confirmar(
        context,
        titulo: 'Tornar administrador?',
        mensagem: '${user.name} vai poder excluir produtos e mudar a função '
            'de outras pessoas.',
        acao: 'Confirmar',
      );
      if (!ok || !mounted) return;
    }

    setState(() => _salvando = true);
    try {
      await Services.read(context).users.updateRole(user.id, role);
      if (!mounted) return;
      mostrarAviso(context, 'Função alterada para ${role.label}');
      Navigator.pop(context);
    } on Exception {
      if (!mounted) return;
      mostrarAviso(context, 'Não foi possível alterar a função.');
      setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Membro da equipe')),
      body: ConteudoDeStream<AppUser?>(
        stream: _user,
        builder: (context, user) {
          if (user == null) {
            return const EstadoVazio(
              icone: Icons.person_off_outlined,
              titulo: 'Usuário não encontrado',
            );
          }
          final role = _roleEscolhido ?? user.role;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Center(child: Avatar(usuario: user, raio: 40)),
              const SizedBox(height: 14),
              Text(
                user.name,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                user.email,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textoSuave),
              ),
              const TituloDeSecao('Função'),
              Card(
                child: Column(
                  children: [
                    for (final r in UserRole.values)
                      ListTile(
                        selected: r == role,
                        leading: Icon(
                          r == role
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                        ),
                        title: Text(r.label),
                        subtitle: Text(r.descricao),
                        onTap: () => setState(() => _roleEscolhido = r),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _salvando || role == user.role
                    ? null
                    : () => _salvar(user, role),
                child: RotuloOuProgresso('Salvar', ocupado: _salvando),
              ),
            ],
          );
        },
      ),
    );
  }
}
