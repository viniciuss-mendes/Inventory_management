import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Shared frame of the sign-in screens: logo, title, error message and form.
class LayoutAutenticacao extends StatelessWidget {
  const LayoutAutenticacao({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.children,
    this.erro,
  });

  final String titulo;
  final String subtitulo;
  final String? erro;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: Navigator.canPop(context) ? AppBar() : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: _Logo(),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      titulo,
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitulo,
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textoSuave,
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (erro case final erro?) ...[
                      _FaixaDeErro(erro),
                      const SizedBox(height: 16),
                    ],
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.destaque,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Icon(
        Icons.inventory_2_outlined,
        size: 34,
        color: AppColors.sobreDestaque,
      ),
    );
  }
}

class _FaixaDeErro extends StatelessWidget {
  const _FaixaDeErro(this.mensagem);

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.critico.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.critico.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.critico),
            const SizedBox(width: 12),
            Expanded(child: Text(mensagem)),
          ],
        ),
      ),
    );
  }
}

/// Password field with a button to show what was typed.
class CampoDeSenha extends StatefulWidget {
  const CampoDeSenha({
    super.key,
    required this.controller,
    required this.label,
    required this.validator,
    this.nova = false,
    this.aoEnviar,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;

  /// Whether the user is choosing a password rather than typing an existing one.
  final bool nova;
  final VoidCallback? aoEnviar;

  @override
  State<CampoDeSenha> createState() => _CampoDeSenhaState();
}

class _CampoDeSenhaState extends State<CampoDeSenha> {
  bool _visivel = false;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: !_visivel,
      autofillHints: [
        widget.nova ? AutofillHints.newPassword : AutofillHints.password,
      ],
      textInputAction:
          widget.aoEnviar == null ? TextInputAction.next : TextInputAction.done,
      onFieldSubmitted: (_) => widget.aoEnviar?.call(),
      validator: widget.validator,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _visivel ? 'Ocultar senha' : 'Mostrar senha',
          icon: Icon(_visivel ? Icons.visibility_off : Icons.visibility),
          onPressed: () => setState(() => _visivel = !_visivel),
        ),
      ),
    );
  }
}

/// Label of a button that turns into a spinner while [ocupado].
class RotuloOuProgresso extends StatelessWidget {
  const RotuloOuProgresso(this.texto, {super.key, required this.ocupado});

  final String texto;
  final bool ocupado;

  @override
  Widget build(BuildContext context) {
    if (!ocupado) return Text(texto);
    return const SizedBox.square(
      dimension: 22,
      child: CircularProgressIndicator(strokeWidth: 2.5),
    );
  }
}

/// Returns an error message when [valor] does not look like an email.
String? validarEmail(String? valor) {
  final email = valor?.trim() ?? '';
  if (email.isEmpty) return 'Digite o e-mail';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
    return 'E-mail mal formatado';
  }
  return null;
}
