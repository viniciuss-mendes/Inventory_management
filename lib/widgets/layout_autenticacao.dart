import 'package:material_ui/material_ui.dart';

import '../models/politica_de_senha.dart';
import '../theme/app_theme.dart';
import 'foto.dart';
import 'layout.dart';

/// Shared frame of the sign-in screens: a shelf of floating items, title, error
/// message and form. The items sit above the form on narrow screens and next to
/// it on wide ones.
class LayoutAutenticacao extends StatelessWidget {
  const LayoutAutenticacao({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.children,
    this.erro,
    this.cena = cenaPadrao,
  });

  final String titulo;
  final String subtitulo;
  final String? erro;
  final List<ItemFlutuante> cena;
  final List<Widget> children;

  static const cenaPadrao = [
    ItemFlutuante('cesta', Alignment(0.05, 0.95), tamanho: 150),
    ItemFlutuante('leite', Alignment(-0.78, 0.35), tamanho: 132, giro: -0.12),
    ItemFlutuante('banana', Alignment(0.86, 0.5), tamanho: 118, giro: 0.1),
    ItemFlutuante('cafe', Alignment(0.6, -0.8), tamanho: 112, giro: 0.14),
    ItemFlutuante('maca', Alignment(-0.2, -0.5), tamanho: 84),
    ItemFlutuante(
      'detergente',
      Alignment(-0.95, -0.95),
      tamanho: 92,
      giro: 0.2,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final amplo = MediaQuery.sizeOf(context).width >= larguraAmpla;
    return Scaffold(
      body: SafeArea(
        child: amplo
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(flex: 6, child: _Painel(cena)),
                    Expanded(flex: 5, child: _formulario(context, amplo)),
                  ],
                ),
              )
            : _formulario(context, amplo),
      ),
    );
  }

  Widget _formulario(BuildContext context, bool amplo) {
    final voltar = Navigator.canPop(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(amplo ? 48 : 20, 12, amplo ? 48 : 20, 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (amplo) ...[
                  if (voltar)
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: BackButton(),
                    ),
                  const SizedBox(height: 8),
                ] else ...[
                  SizedBox(
                    height: 200,
                    child: Vitrine(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            left: 130,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(0, 12, 8, 6),
                              child: CenaFlutuante(
                                // The last one would reach the name.
                                cena.take(5).toList(),
                                escala: 0.66,
                              ),
                            ),
                          ),
                          Positioned(
                            left: voltar ? 6 : 18,
                            top: voltar ? 6 : 18,
                            child: voltar
                                ? const BackButton(color: Cores.sobreVitrine)
                                : const Marca(
                                    tamanho: 32,
                                    cor: Cores.sobreVitrine,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                ],
                Semantics(
                  header: true,
                  child: Text(
                    titulo,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitulo,
                  style: context.textoSuave.copyWith(fontSize: 15.5),
                ),
                const SizedBox(height: 24),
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
    );
  }
}

/// What fills half of a wide screen.
class _Painel extends StatelessWidget {
  const _Painel(this.cena);

  final List<ItemFlutuante> cena;

  @override
  Widget build(BuildContext context) {
    return Vitrine(
      raio: 40,
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Marca(tamanho: 38, cor: Cores.sobreVitrine),
            Expanded(
              child: LayoutBuilder(
                builder: (context, limites) => CenaFlutuante(
                  cena,
                  escala: (limites.biggest.shortestSide / 300).clamp(0.7, 1.9),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Saiba o que tem, o que falta\ne o que está para vencer.',
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(color: Cores.sobreVitrine),
            ),
            const SizedBox(height: 10),
            const Text(
              'Em casa ou no seu negócio, com quem divide a tarefa com você.',
              style: TextStyle(fontSize: 16, color: Cores.sobreVitrineSuave),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaixaDeErro extends StatelessWidget {
  const _FaixaDeErro(this.mensagem);

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    final cor = context.cores.critico;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: cor),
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
      enableSuggestions: false,
      autocorrect: false,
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

/// Strength of a new password and what it still lacks, updated while typing.
class ForcaDaSenha extends StatelessWidget {
  const ForcaDaSenha({
    super.key,
    required this.senha,
    this.pessoais = const [],
  });

  final String senha;
  final List<String> pessoais;

  @override
  Widget build(BuildContext context) {
    final cores = context.cores;
    final atendidos = PoliticaDeSenha.atendidos(senha, pessoais: pessoais);
    final forca = PoliticaDeSenha.forca(senha, pessoais: pessoais);
    final completa = atendidos.length == RequisitoDeSenha.values.length;
    final (rotulo, cor) = switch (forca) {
      0 => ('', cores.borda),
      _ when !completa => ('Ainda falta', cores.alerta),
      < 0.85 => ('Boa', cores.positivo),
      _ => ('Forte', cores.positivo),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: forca,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  color: cor,
                  backgroundColor: cores.superficieAlta,
                ),
              ),
            ),
            if (rotulo.isNotEmpty) ...[
              const SizedBox(width: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  rotulo,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        for (final r in RequisitoDeSenha.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: MergeSemantics(
              child: Row(
                children: [
                  Icon(
                    atendidos.contains(r)
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 17,
                    semanticLabel:
                        atendidos.contains(r) ? 'Cumprido:' : 'Falta:',
                    color: atendidos.contains(r)
                        ? cores.positivo
                        : cores.textoSuave,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(r.label, style: context.textoSuave)),
                ],
              ),
            ),
          ),
      ],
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
