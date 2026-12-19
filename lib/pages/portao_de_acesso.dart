import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import '../repositories/auth_repository.dart';
import '../services/services.dart';
import '../widgets/estados.dart';
import '../widgets/layout_autenticacao.dart';
import 'pagina_login.dart';
import 'pagina_principal.dart';

/// Shows the screen that matches the session: login, profile completion,
/// waiting for approval, or the app itself.
class PortaoDeAcesso extends StatefulWidget {
  const PortaoDeAcesso({super.key});

  @override
  State<PortaoDeAcesso> createState() => _PortaoDeAcessoState();
}

class _PortaoDeAcessoState extends State<PortaoDeAcesso> {
  late final Stream<AuthUser?> _conta;

  @override
  void initState() {
    super.initState();
    _conta = Services.read(context).auth.watchUser();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      child: ConteudoDeStream<AuthUser?>(
        stream: _conta,
        builder: (context, conta) => conta == null
            ? const PaginaLogin()
            : _Perfil(key: ValueKey(conta.id), conta: conta),
      ),
    );
  }
}

class _Perfil extends StatefulWidget {
  const _Perfil({super.key, required this.conta});

  final AuthUser conta;

  @override
  State<_Perfil> createState() => _PerfilState();
}

class _PerfilState extends State<_Perfil> {
  late final Stream<AppUser?> _usuario;

  @override
  void initState() {
    super.initState();
    _usuario = Services.read(context).users.watchById(widget.conta.id);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _usuario,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const EstadoVazio(
            icone: Icons.cloud_off,
            titulo: 'Não foi possível carregar seu perfil',
            mensagem: 'Verifique sua conexão ou entre de novo.',
            acao: _BotaoSair(),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final usuario = snapshot.data;
        if (usuario == null) return _CompletarCadastro(conta: widget.conta);
        if (!usuario.role.canManageStock) {
          return EstadoVazio(
            icone: Icons.hourglass_top,
            titulo: 'Aguardando aprovação',
            mensagem: 'Sua conta (${usuario.email}) foi criada. Assim que um '
                'administrador liberar seu acesso, o app abre sozinho aqui.',
            acao: const _BotaoSair(),
          );
        }
        return PaginaPrincipal(usuario: usuario);
      },
    );
  }
}

class _BotaoSair extends StatelessWidget {
  const _BotaoSair();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.logout),
      label: const Text('Sair'),
      onPressed: () => Services.read(context).auth.signOut(),
    );
  }
}

/// Asks for the name of an account that has no profile yet, which is the case
/// on the first sign in with Google.
class _CompletarCadastro extends StatefulWidget {
  const _CompletarCadastro({required this.conta});

  final AuthUser conta;

  @override
  State<_CompletarCadastro> createState() => _CompletarCadastroState();
}

class _CompletarCadastroState extends State<_CompletarCadastro> {
  late final _nome = TextEditingController(text: widget.conta.name);
  final _formKey = GlobalKey<FormState>();
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_enviando || !_formKey.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await Services.read(context).users.create(
            AppUser(
              id: widget.conta.id,
              name: _nome.text.trim(),
              email: widget.conta.email,
              role: UserRole.pending,
            ),
          );
    } on Exception {
      if (mounted) setState(() => _erro = AuthFailure.unknown.mensagem);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutAutenticacao(
      titulo: 'Complete seu cadastro',
      subtitulo: 'É assim que a equipe vai ver você.',
      erro: _erro,
      children: [
        Form(
          key: _formKey,
          child: TextFormField(
            key: const Key('campo-nome'),
            controller: _nome,
            textCapitalization: TextCapitalization.words,
            onFieldSubmitted: (_) => _salvar(),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Digite o nome' : null,
            decoration: const InputDecoration(
              labelText: 'Nome',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _enviando ? null : _salvar,
          child: RotuloOuProgresso('Continuar', ocupado: _enviando),
        ),
        const SizedBox(height: 12),
        const _BotaoSair(),
      ],
    );
  }
}
