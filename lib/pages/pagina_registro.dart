import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import '../repositories/auth_repository.dart';
import '../services/services.dart';
import '../widgets/curved_header.dart';
import '../widgets/gradient_button.dart';
import '../widgets/message_dialog.dart';
import 'pagina_login.dart';

class PaginaRegistro extends StatefulWidget {
  const PaginaRegistro({super.key});

  @override
  State<PaginaRegistro> createState() => _PaginaRegistroState();
}

class _PaginaRegistroState extends State<PaginaRegistro> {
  final _controllerEmail = TextEditingController();
  final _controllerSenha = TextEditingController();
  final _controllerSenhaConfirma = TextEditingController();
  final _controllerNome = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _enviando = false;

  @override
  void dispose() {
    _controllerEmail.dispose();
    _controllerSenha.dispose();
    _controllerSenhaConfirma.dispose();
    _controllerNome.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    if (_enviando || !_formKey.currentState!.validate()) return;

    final services = Services.of(context);
    final email = _controllerEmail.text.trim();
    final nome = _controllerNome.text.trim();
    setState(() => _enviando = true);

    try {
      final userId = await services.auth.register(
        email: email,
        password: _controllerSenha.text,
      );
      // New accounts wait for an administrator to grant them a role.
      await services.users.create(
        AppUser(id: userId, name: nome, email: email, role: UserRole.pending),
      );

      if (!mounted) return;
      await showMessageDialog(
        context,
        title: 'Conta criada',
        message: 'Sua conta foi criada com sucesso!',
      );
      if (!mounted) return;
      await Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const PaginaLogin()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      await showMessageDialog(
        context,
        title: 'Erro!',
        message: _mensagemDeErro(e.failure),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  String _mensagemDeErro(AuthFailure failure) {
    switch (failure) {
      case AuthFailure.emailInUse:
        return 'Este e-mail já está sendo utilizado!';
      case AuthFailure.invalidEmail:
        return 'E-mail mal formatado!';
      case AuthFailure.weakPassword:
        return 'Senha deve ter pelo menos 6 dígitos!';
      case AuthFailure.invalidCredentials:
      case AuthFailure.unknown:
        return 'Não foi possível criar a conta. Tente novamente.';
    }
  }

  String? _validarSenha(String? value) {
    if (value == null || value.isEmpty) return 'Digite a senha';
    if (_controllerSenhaConfirma.text != _controllerSenha.text) {
      return 'As senhas devem ser iguais';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CurvedHeaderAppBar(
        title: 'inVentory',
        color: Color.fromARGB(255, 252, 127, 89),
        titleColor: Color.fromARGB(255, 255, 206, 190),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.fromARGB(255, 255, 143, 105),
              Color.fromARGB(255, 242, 232, 237),
            ],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SizedBox(
                width: 128,
                height: 128,
                child: Image.asset('assets/images/welcome.png'),
              ),
              TextFormField(
                key: const Key('campo-email'),
                style: const TextStyle(fontSize: 20, color: Colors.black),
                decoration: const InputDecoration(
                  labelText: 'E-mail',
                  hintText: 'Digite o e-mail',
                ),
                keyboardType: TextInputType.emailAddress,
                controller: _controllerEmail,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Nenhum e-mail fornecido'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const Key('campo-senha'),
                style: const TextStyle(fontSize: 20, color: Colors.black),
                decoration: const InputDecoration(
                  labelText: 'Senha',
                  hintText: 'Crie uma senha',
                ),
                obscureText: true,
                controller: _controllerSenha,
                validator: _validarSenha,
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const Key('campo-confirma-senha'),
                style: const TextStyle(fontSize: 20, color: Colors.black),
                decoration: const InputDecoration(
                  labelText: 'Confirmar senha',
                  hintText: 'Digite a senha novamente',
                ),
                obscureText: true,
                controller: _controllerSenhaConfirma,
                validator: _validarSenha,
              ),
              const SizedBox(height: 20),
              TextFormField(
                key: const Key('campo-nome'),
                style: const TextStyle(fontSize: 20, color: Colors.black),
                decoration: const InputDecoration(
                  labelText: 'Nome',
                  hintText: 'Digite seu nome',
                ),
                controller: _controllerNome,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Digite o nome'
                    : null,
              ),
              const SizedBox(height: 35),
              GradientButton(
                label: 'Cadastrar',
                iconAsset: 'assets/images/check.png',
                colors: const [
                  Color.fromARGB(255, 240, 81, 17),
                  Color.fromARGB(255, 237, 212, 134),
                ],
                onPressed: _enviando ? null : _cadastrar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
