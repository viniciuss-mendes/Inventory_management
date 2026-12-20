import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Card with a key number.
class Indicador extends StatelessWidget {
  const Indicador({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.valor,
    required this.detalhe,
    this.cor,
    this.aoTocar,
  });

  final IconData icone;
  final String rotulo;
  final String valor;
  final String detalhe;

  /// Status color of the icon. Null when there is nothing to warn about.
  final Color? cor;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    const suave = TextStyle(fontSize: 13, color: AppColors.textoSuave);
    return Card(
      child: InkWell(
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icone, size: 18, color: cor ?? AppColors.textoSuave),
                  const SizedBox(width: 6),
                  Expanded(child: Text(rotulo, style: suave)),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(detalhe, style: suave),
            ],
          ),
        ),
      ),
    );
  }
}

/// Four indicators: side by side when there is room, two by two otherwise.
class GradeDeIndicadores extends StatelessWidget {
  const GradeDeIndicadores(this.indicadores, {super.key});

  final List<Indicador> indicadores;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        final colunas = limites.maxWidth >= 760 ? 4 : 2;
        return Column(
          spacing: 12,
          children: [
            for (var i = 0; i < indicadores.length; i += colunas)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    for (final indicador in indicadores.skip(i).take(colunas))
                      Expanded(child: indicador),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
