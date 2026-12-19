import 'package:material_ui/material_ui.dart';

import '../repositories/auth_repository.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/layout_autenticacao.dart';
import 'pagina_recuperar_senha.dart';
import 'pagina_registro.dart';

/// Email and Google sign in. `PortaoDeAcesso` replaces this screen as soon as
/// the session starts, so there is no navigation here on success.
class PaginaLogin extends StatefulWidget {
  const PaginaLogin({super.key});

  @override
  State<PaginaLogin> createState() => _PaginaLoginState();
}

class _PaginaLoginState extends State<PaginaLogin> {
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _executar(Future<void> Function(AuthRepository) entrar) async {
    if (_enviando) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await entrar(Services.read(context).auth);
    } on AuthException catch (e) {
      if (mounted && e.failure != AuthFailure.canceled) {
        setState(() => _erro = e.failure.mensagem);
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _entrarComEmail() {
    if (!_formKey.currentState!.validate()) return;
    _executar(
      (auth) => auth.signIn(email: _email.text.trim(), password: _senha.text),
    );
  }

  void _abrir(Widget pagina) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => pagina));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutAutenticacao(
      titulo: 'Bem-vindo de volta',
      subtitulo: 'Entre para controlar o estoque da sua empresa.',
      erro: _erro,
      children: [
        Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                key: const Key('campo-email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: validarEmail,
                decoration: const InputDecoration(
                  labelText: 'E-mail',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
              ),
              const SizedBox(height: 14),
              CampoDeSenha(
                key: const Key('campo-senha'),
                controller: _senha,
                label: 'Senha',
                aoEnviar: _entrarComEmail,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Digite a senha' : null,
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () =>
                _abrir(PaginaRecuperarSenha(email: _email.text.trim())),
            child: const Text('Esqueci minha senha'),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _enviando ? null : _entrarComEmail,
          child: RotuloOuProgresso('Entrar', ocupado: _enviando),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Row(
            children: [
              Expanded(child: Divider()),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'ou',
                  style: TextStyle(color: AppColors.textoSuave),
                ),
              ),
              Expanded(child: Divider()),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: _enviando
              ? null
              : () => _executar((auth) => auth.signInWithGoogle()),
          icon: const Icon(Icons.account_circle_outlined),
          label: const Text('Continuar com Google'),
        ),
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Ainda não tem conta?',
              style: TextStyle(color: AppColors.textoSuave),
            ),
            TextButton(
              onPressed: () => _abrir(const PaginaRegistro()),
              child: const Text('Criar conta'),
            ),
          ],
        ),
      ],
    );
  }
}
