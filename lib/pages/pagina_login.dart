import 'package:material_ui/material_ui.dart';

import '../repositories/auth_repository.dart';
import '../services/services.dart';
import '../widgets/curved_header.dart';
import '../widgets/gradient_button.dart';
import '../widgets/message_dialog.dart';
import 'pagina_principal.dart';
import 'pagina_registro.dart';

class PaginaLogin extends StatefulWidget {
  const PaginaLogin({super.key});

  @override
  State<PaginaLogin> createState() => _PaginaLoginState();
}

class _PaginaLoginState extends State<PaginaLogin> {
  final _controllerEmail = TextEditingController();
  final _controllerSenha = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _enviando = false;

  @override
  void dispose() {
    _controllerEmail.dispose();
    _controllerSenha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_enviando || !_formKey.currentState!.validate()) return;

    final services = Services.of(context);
    final navigator = Navigator.of(context);
    setState(() => _enviando = true);

    try {
      final userId = await services.auth.signIn(
        email: _controllerEmail.text.trim(),
        password: _controllerSenha.text,
      );
      navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) => PaginaPrincipal(loggedUserId: userId),
        ),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      final credenciais = e.failure == AuthFailure.invalidCredentials ||
          e.failure == AuthFailure.invalidEmail;
      await showMessageDialog(
        context,
        title: credenciais
            ? 'Credenciais incorretas ou mal formatadas!'
            : 'Não foi possível entrar. Tente novamente.',
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _abrirRegistro() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PaginaRegistro()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CurvedHeaderAppBar(
        title: 'inVentory',
        color: Color.fromARGB(255, 252, 127, 89),
        titleColor: Color.fromARGB(255, 255, 206, 190),
        automaticallyImplyLeading: false,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.fromARGB(255, 255, 143, 105),
              Color.fromARGB(255, 250, 183, 153),
              Color.fromARGB(255, 245, 223, 211),
              Color.fromARGB(255, 251, 170, 215),
            ],
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SizedBox(
                width: 128,
                height: 128,
                child: Image.asset('assets/images/logo1.png'),
              ),
              TextFormField(
                key: const Key('campo-email'),
                style: const TextStyle(fontSize: 20, color: Colors.black),
                decoration: const InputDecoration(
                  labelText: 'Email:',
                  hintText: 'Digite o Email',
                ),
                keyboardType: TextInputType.emailAddress,
                controller: _controllerEmail,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Nenhum email fornecido'
                    : null,
              ),
              TextFormField(
                key: const Key('campo-senha'),
                style: const TextStyle(fontSize: 20, color: Colors.black),
                decoration: const InputDecoration(
                  labelText: 'Senha:',
                  hintText: 'Digite a senha',
                ),
                obscureText: true,
                controller: _controllerSenha,
                validator: (value) => (value == null || value.isEmpty)
                    ? 'Nenhuma senha fornecida'
                    : null,
              ),
              const SizedBox(height: 30),
              GradientButton(
                label: 'Login',
                iconAsset: 'assets/images/login1.png',
                colors: const [Color(0xFFF58524), Color(0xFFF92B7F)],
                onPressed: _enviando ? null : _entrar,
              ),
              const SizedBox(height: 20),
              GradientButton(
                label: 'Cadastre-se',
                iconAsset: 'assets/images/cadastro.png',
                colors: const [
                  Color.fromARGB(255, 15, 0, 232),
                  Color(0xFFF92B7F),
                ],
                onPressed: _abrirRegistro,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
