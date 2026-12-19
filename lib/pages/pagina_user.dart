import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import '../services/services.dart';

/// Shows a user and lets an administrator change their role.
class PaginaUser extends StatefulWidget {
  const PaginaUser({super.key, required this.userId});

  final String userId;

  @override
  State<PaginaUser> createState() => _PaginaUserState();
}

class _PaginaUserState extends State<PaginaUser> {
  late final Future<AppUser?> _user;
  UserRole? _roleEscolhido;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _user = Services.read(context).users.getById(widget.userId);
  }

  Future<void> _salvar(AppUser user) async {
    final role = _roleEscolhido;
    if (role == null || role == user.role || _salvando) return;

    final services = Services.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _salvando = true);

    try {
      await services.users.updateRole(user.id, role);
      messenger.showSnackBar(
        SnackBar(content: Text('Função alterada para ${role.label}')),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não foi possível alterar a função.')),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppUser?>(
      future: _user,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Algo deu errado. Tente novamente.')),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const Scaffold(
            body: Center(child: Text('Usuário não encontrado')),
          );
        }

        final role = _roleEscolhido ?? user.role;
        return Scaffold(
          appBar: AppBar(title: Text(user.name), centerTitle: true),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Center(
                child: CircleAvatar(
                  radius: 75,
                  backgroundImage: AssetImage('assets/images/nopic.png'),
                ),
              ),
              const SizedBox(height: 20),
              _Linha(rotulo: 'Nome', valor: user.name),
              _Linha(rotulo: 'E-mail', valor: user.email),
              _Linha(rotulo: 'Função', valor: user.role.label),
              const SizedBox(height: 20),
              const Text('Alterar função', style: TextStyle(fontSize: 15)),
              const SizedBox(height: 8),
              SegmentedButton<UserRole>(
                key: const Key('seletor-funcao'),
                segments: [
                  for (final r in UserRole.values)
                    ButtonSegment(value: r, label: Text(r.label)),
                ],
                selected: {role},
                onSelectionChanged: (selecao) {
                  setState(() => _roleEscolhido = selecao.first);
                },
              ),
              const SizedBox(height: 20),
              Center(
                child: ElevatedButton(
                  onPressed: (_salvando || role == user.role)
                      ? null
                      : () => _salvar(user),
                  child: const Text('Salvar'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({required this.rotulo, required this.valor});

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 1),
      padding: const EdgeInsets.all(10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(rotulo, style: const TextStyle(fontSize: 15)),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
