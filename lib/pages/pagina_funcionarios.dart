import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/estados.dart';
import '../widgets/itens.dart';
import 'pagina_user.dart';

/// The team, with the people waiting for approval first.
class PaginaFuncionarios extends StatefulWidget {
  const PaginaFuncionarios({super.key});

  @override
  State<PaginaFuncionarios> createState() => _PaginaFuncionariosState();
}

class _PaginaFuncionariosState extends State<PaginaFuncionarios> {
  late final Stream<List<AppUser>> _usuarios;

  @override
  void initState() {
    super.initState();
    _usuarios = Services.read(context).users.watchManageable();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Equipe')),
      body: ConteudoDeStream<List<AppUser>>(
        stream: _usuarios,
        builder: (context, usuarios) {
          if (usuarios.isEmpty) {
            return const EstadoVazio(
              icone: Icons.groups_outlined,
              titulo: 'Ninguém na equipe ainda',
              mensagem: 'Quem criar uma conta no app aparece aqui para você '
                  'aprovar.',
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              ..._grupo('Aguardando aprovação', UserRole.pending, usuarios),
              ..._grupo('Funcionários', UserRole.employee, usuarios),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _grupo(String titulo, UserRole role, List<AppUser> todos) {
    final usuarios = todos.where((u) => u.role == role).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    if (usuarios.isEmpty) return const [];
    return [
      TituloDeSecao(titulo),
      for (final usuario in usuarios)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: ListTile(
              leading: Avatar(usuario: usuario),
              title: Text(usuario.name.isEmpty ? usuario.email : usuario.name),
              subtitle: Text(
                usuario.email,
                style: const TextStyle(color: AppColors.textoSuave),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PaginaUser(userId: usuario.id),
                ),
              ),
            ),
          ),
        ),
    ];
  }
}
