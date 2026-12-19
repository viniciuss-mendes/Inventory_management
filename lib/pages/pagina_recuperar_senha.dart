import 'package:material_ui/material_ui.dart';

import '../repositories/auth_repository.dart';
import '../services/services.dart';
import '../widgets/estados.dart';
import '../widgets/layout_autenticacao.dart';

class PaginaRecuperarSenha extends StatefulWidget {
  const PaginaRecuperarSenha({super.key, this.email = ''});

  /// What the user had already typed on the login screen.
  final String email;

  @override
  State<PaginaRecuperarSenha> createState() => _PaginaRecuperarSenhaState();
}

class _PaginaRecuperarSenhaState extends State<PaginaRecuperarSenha> {
  late final _email = TextEditingController(text: widget.email);
  final _formKey = GlobalKey<FormState>();
  bool _enviando = false;
  bool _enviado = false;
  String? _erro;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_enviando || !_formKey.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      await Services.read(context).auth.sendPasswordReset(_email.text.trim());
      if (mounted) setState(() => _enviado = true);
    } on AuthException catch (e) {
      if (mounted) setState(() => _erro = e.failure.mensagem);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_enviado) {
      return Scaffold(
        appBar: AppBar(),
        body: EstadoVazio(
          icone: Icons.mark_email_read_outlined,
          titulo: 'Confira seu e-mail',
          mensagem: 'Se houver uma conta com ${_email.text.trim()}, você vai '
              'receber um link para criar uma nova senha.',
          acao: FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Voltar ao login'),
          ),
        ),
      );
    }
    return LayoutAutenticacao(
      titulo: 'Recuperar senha',
      subtitulo: 'Enviamos um link para você criar uma nova.',
      erro: _erro,
      children: [
        Form(
          key: _formKey,
          child: TextFormField(
            key: const Key('campo-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            onFieldSubmitted: (_) => _enviar(),
            validator: validarEmail,
            decoration: const InputDecoration(
              labelText: 'E-mail',
              prefixIcon: Icon(Icons.mail_outline),
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _enviando ? null : _enviar,
          child: RotuloOuProgresso('Enviar link', ocupado: _enviando),
        ),
      ],
    );
  }
}
