import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../services/services.dart';
import '../widgets/curved_header.dart';
import 'pagina_estoque.dart';
import 'pagina_funcionarios.dart';
import 'pagina_login.dart';

class PaginaPrincipal extends StatefulWidget {
  const PaginaPrincipal({super.key, required this.loggedUserId});

  final String loggedUserId;

  @override
  State<PaginaPrincipal> createState() => _PaginaPrincipalState();
}

class _PaginaPrincipalState extends State<PaginaPrincipal> {
  late final Future<AppUser?> _user;

  @override
  void initState() {
    super.initState();
    _user = Services.read(context).users.getById(widget.loggedUserId);
  }

  Future<void> _sair() async {
    final navigator = Navigator.of(context);
    await Services.read(context).auth.signOut();
    await navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const PaginaLogin()),
      (route) => false,
    );
  }

  void _abrir(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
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
        return Scaffold(
          appBar: CurvedHeaderAppBar(
            title: 'Home',
            color: const Color.fromARGB(255, 252, 109, 66),
            titleColor: const Color.fromARGB(255, 254, 203, 187),
            leading: IconButton(
              tooltip: 'Sair',
              icon: const Icon(Icons.exit_to_app, size: 26),
              onPressed: _sair,
            ),
          ),
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.fromARGB(255, 255, 143, 105),
                  Color.fromARGB(255, 255, 205, 182),
                  Color.fromARGB(255, 245, 223, 211),
                ],
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _botoes(user),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _botoes(AppUser? user) {
    if (user == null || !user.role.canManageStock) {
      return const [_SemPermissao()];
    }
    return [
      _BotaoImagem(
        asset: 'assets/images/estoque.png',
        label: 'Estoque',
        onTap: () => _abrir(const PaginaEstoque()),
      ),
      if (user.role.canManageUsers)
        _BotaoImagem(
          asset: 'assets/images/funcionarios.png',
          label: 'Funcionários',
          onTap: () => _abrir(const PaginaFuncionarios()),
        ),
    ];
  }
}

class _SemPermissao extends StatelessWidget {
  const _SemPermissao();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Icon(Icons.warning),
        Text(
          'Você não tem permissão para visualizar essa página',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, color: Colors.black),
        ),
      ],
    );
  }
}

class _BotaoImagem extends StatelessWidget {
  const _BotaoImagem({
    required this.asset,
    required this.label,
    required this.onTap,
  });

  final String asset;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(30)),
            child: Image.asset(asset),
          ),
        ),
      ),
    );
  }
}
