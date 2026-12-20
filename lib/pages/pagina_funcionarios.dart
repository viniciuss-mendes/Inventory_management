import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/estados.dart';
import '../widgets/itens.dart';
import '../widgets/layout.dart';
import 'pagina_user.dart';

/// The team, with the people waiting for approval first.
class PaginaFuncionarios extends StatefulWidget {
  const PaginaFuncionarios({super.key, required this.usuario});

  /// The signed-in administrator, who cannot change their own role.
  final AppUser usuario;

  @override
  State<PaginaFuncionarios> createState() => _PaginaFuncionariosState();
}

class _PaginaFuncionariosState extends State<PaginaFuncionarios> {
  late final Stream<List<AppUser>> _usuarios;

  @override
  void initState() {
    super.initState();
    _usuarios = Services.read(context).users.watchAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Equipe')),
      body: ConteudoDeStream<List<AppUser>>(
        stream: _usuarios,
        builder: (context, usuarios) {
          if (usuarios.every((u) => u.id == widget.usuario.id)) {
            return const EstadoVazio(
              icone: Icons.groups_outlined,
              titulo: 'Ninguém na equipe ainda',
              mensagem: 'Quem criar uma conta no app aparece aqui para você '
                  'aprovar.',
            );
          }
          return ListaCentralizada(
            topo: 0,
            children: [
              ..._grupo('Aguardando aprovação', UserRole.pending, usuarios),
              ..._grupo('Funcionários', UserRole.employee, usuarios),
              ..._grupo('Administradores', UserRole.admin, usuarios),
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
    return [TituloDeSecao(titulo), for (final u in usuarios) _item(u)];
  }

  Widget _item(AppUser usuario) {
    final voce = usuario.id == widget.usuario.id;
    final nome = usuario.name.isEmpty ? usuario.email : usuario.name;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          leading: Avatar(usuario: usuario),
          title: Text(voce ? '$nome (você)' : nome),
          subtitle: Text(
            usuario.email,
            style: const TextStyle(color: AppColors.textoSuave),
          ),
          trailing: voce ? null : const Icon(Icons.chevron_right),
          onTap: voce
              ? null
              : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PaginaUser(userId: usuario.id),
                    ),
                  ),
        ),
      ),
    );
  }
}
