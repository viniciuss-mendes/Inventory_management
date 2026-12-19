import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../services/services.dart';
import 'pagina_user.dart';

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
      appBar: AppBar(title: const Text('Funcionários'), centerTitle: true),
      body: StreamBuilder<List<AppUser>>(
        stream: _usuarios,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final usuarios = snapshot.data!;
          if (usuarios.isEmpty) {
            return const Center(child: Text('Nada por aqui ainda'));
          }

          return ListView.builder(
            itemCount: usuarios.length,
            itemBuilder: (context, i) {
              final usuario = usuarios[i];
              return Card(
                child: ListTile(
                  title:
                      Text(usuario.name.isEmpty ? usuario.email : usuario.name),
                  subtitle: Text('${usuario.email}\n${usuario.role.label}'),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PaginaUser(userId: usuario.id),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
