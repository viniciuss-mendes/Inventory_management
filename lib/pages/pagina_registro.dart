import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/produto.dart';
import '../models/user_role.dart';
import '../repositories/auth_repository.dart';
import '../services/services.dart';
import '../widgets/layout_autenticacao.dart';

class PaginaRegistro extends StatefulWidget {
  const PaginaRegistro({super.key});

  @override
  State<PaginaRegistro> createState() => _PaginaRegistroState();
}

class _PaginaRegistroState extends State<PaginaRegistro> {
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _enviando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    if (_enviando || !_formKey.currentState!.validate()) return;

    final services = Services.read(context);
    // The account stores the email in lowercase, and the security rules require
    // the profile to match it.
    final email = _email.text.trim().toLowerCase();
    final nome = _nome.text.trim();
    setState(() {
      _enviando = true;
      _erro = null;
    });

    try {
      final id = await services.auth.register(
        email: email,
        password: _senha.text,
      );
      try {
        // New accounts wait for an administrator to grant them a role.
        await services.users.create(
          AppUser(id: id, name: nome, email: email, role: UserRole.pending),
        );
      } on Exception {
        // The account exists and is signed in. The screen below this one asks
        // for the name again, so the sign-up can still be finished.
      }
      // The session has started: reveal the screen that matches it.
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthException catch (e) {
      if (mounted) setState(() => _erro = e.failure.mensagem);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutAutenticacao(
      titulo: 'Crie sua conta',
      subtitulo: 'Um administrador libera seu acesso em seguida.',
      erro: _erro,
      children: [
        Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                key: const Key('campo-nome'),
                controller: _nome,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(Produto.limiteDeTexto),
                ],
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Digite o nome' : null,
                decoration: const InputDecoration(
                  labelText: 'Nome',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 14),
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
                label: 'Senha (mínimo 6 caracteres)',
                nova: true,
                validator: (v) => (v == null || v.length < 6)
                    ? AuthFailure.weakPassword.mensagem
                    : null,
              ),
              const SizedBox(height: 14),
              CampoDeSenha(
                key: const Key('campo-confirma-senha'),
                controller: _confirmacao,
                label: 'Confirmar senha',
                nova: true,
                aoEnviar: _cadastrar,
                validator: (v) =>
                    v == _senha.text ? null : 'As senhas devem ser iguais',
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _enviando ? null : _cadastrar,
          child: RotuloOuProgresso('Criar conta', ocupado: _enviando),
        ),
      ],
    );
  }
}
