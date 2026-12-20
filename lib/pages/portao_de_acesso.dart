import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/espaco.dart';
import '../models/produto.dart';
import '../repositories/auth_repository.dart';
import '../services/services.dart';
import '../services/sessao.dart';
import '../widgets/convites.dart';
import '../widgets/estados.dart';
import '../widgets/foto.dart';
import '../widgets/layout_autenticacao.dart';
import 'pagina_login.dart';
import 'pagina_novo_espaco.dart';
import 'pagina_principal.dart';

/// Shows the screen that matches the session: login, profile completion, email
/// confirmation, the first space, or the app itself.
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
  late bool _verificado = widget.conta.verified;

  @override
  void initState() {
    super.initState();
    _usuario = Services.read(context).users.watchById(widget.conta.id);
  }

  @override
  Widget build(BuildContext context) {
    return ConteudoDeStream<AppUser?>(
      stream: _usuario,
      acaoNoErro: const _BotaoSair(),
      builder: (context, usuario) {
        if (usuario == null) return _CompletarCadastro(conta: widget.conta);
        if (!_verificado) {
          return _ConfirmarEmail(
            email: widget.conta.email,
            aoConfirmar: () => setState(() => _verificado = true),
          );
        }
        return _Espacos(usuario: usuario);
      },
    );
  }
}

/// Opens the space used last, or asks for the first one.
class _Espacos extends StatefulWidget {
  const _Espacos({required this.usuario});

  final AppUser usuario;

  @override
  State<_Espacos> createState() => _EspacosState();
}

class _EspacosState extends State<_Espacos> {
  late final Stream<List<Espaco>> _espacos;
  Sessao? _sessao;

  @override
  void initState() {
    super.initState();
    _espacos = Services.read(context).espacos.watchDe(widget.usuario.id);
  }

  Sessao _abrir(Espaco espaco) {
    final atual = _sessao;
    return _sessao = atual != null && atual.espaco.id == espaco.id
        ? atual.com(espaco)
        : Sessao.abrir(context, widget.usuario, espaco);
  }

  @override
  Widget build(BuildContext context) {
    final preferencias = Services.of(context).preferencias;
    return ConteudoDeStream<List<Espaco>>(
      stream: _espacos,
      acaoNoErro: const _BotaoSair(),
      builder: (context, espacos) {
        if (espacos.isEmpty) {
          return PaginaNovoEspaco(
            usuario: widget.usuario,
            topo: [ConvitesRecebidos(widget.usuario)],
          );
        }
        return ListenableBuilder(
          listenable: preferencias,
          builder: (context, _) {
            final espaco = espacos.firstWhere(
              (e) => e.id == preferencias.espaco,
              orElse: () => espacos.first,
            );
            final sessao = _abrir(espaco);
            // Another space, or another role in it, starts the screens over.
            return PaginaPrincipal(
              key: ValueKey((espaco.id, sessao.papel)),
              sessao: sessao,
              espacos: espacos,
            );
          },
        );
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

/// Waits for the user to open the link sent to [email]. Checks by itself when
/// the user comes back to the app.
class _ConfirmarEmail extends StatefulWidget {
  const _ConfirmarEmail({required this.email, required this.aoConfirmar});

  final String email;
  final VoidCallback aoConfirmar;

  @override
  State<_ConfirmarEmail> createState() => _ConfirmarEmailState();
}

class _ConfirmarEmailState extends State<_ConfirmarEmail> {
  late final AppLifecycleListener _ciclo;
  bool _ocupado = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(onResume: () => _verificar(avisar: false));
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  Future<void> _executar(Future<void> Function(AuthRepository) acao) async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      await acao(Services.read(context).auth);
    } on AuthException catch (e) {
      if (mounted) setState(() => _erro = e.failure.mensagem);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _verificar({bool avisar = true}) {
    return _executar((auth) async {
      final verificado = await auth.checkEmailVerified();
      if (!mounted) return;
      if (verificado) {
        widget.aoConfirmar();
      } else if (avisar) {
        mostrarAviso(context, 'Ainda não confirmado. Abra o link do e-mail.');
      }
    });
  }

  Future<void> _reenviar() {
    return _executar((auth) async {
      await auth.sendEmailVerification();
      if (mounted) mostrarAviso(context, 'Enviamos um novo link.');
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutAutenticacao(
      titulo: 'Confirme seu e-mail',
      subtitulo: 'Enviamos um link para ${widget.email}. Abra o link e volte '
          'para cá: o app percebe sozinho. Se não chegou, olhe também o spam.',
      cena: const [
        ItemFlutuante('cesta', Alignment(0.1, 0.8), tamanho: 190),
        ItemFlutuante('pao', Alignment(-0.6, -0.3), tamanho: 96),
        ItemFlutuante('limao', Alignment(0.8, -0.6), tamanho: 80),
      ],
      erro: _erro,
      children: [
        FilledButton(
          onPressed: _ocupado ? null : _verificar,
          child: RotuloOuProgresso('Já confirmei', ocupado: _ocupado),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _ocupado ? null : _reenviar,
          child: const Text('Enviar de novo'),
        ),
        const SizedBox(height: 12),
        const _BotaoSair(),
      ],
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
      subtitulo: 'É assim que as outras pessoas vão ver você.',
      erro: _erro,
      children: [
        Form(
          key: _formKey,
          child: TextFormField(
            key: const Key('campo-nome'),
            controller: _nome,
            inputFormatters: [
              LengthLimitingTextInputFormatter(Produto.limiteDeTexto),
            ],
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
