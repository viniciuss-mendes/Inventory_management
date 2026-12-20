import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A place the app can go to.
class Destino {
  const Destino(this.rotulo, this.icone, this.iconeAtivo, {this.avisos = 0});

  final String rotulo;
  final IconData icone;
  final IconData iconeAtivo;
  final int avisos;
}

/// Space that the floating bar takes at the bottom of narrow screens.
const alturaDaBarra = 96.0;

/// Navigation that floats over the content on frosted glass: a pill at the
/// bottom of narrow screens, a panel at the side of wide ones.
class NavegacaoFlutuante extends StatelessWidget {
  const NavegacaoFlutuante({
    super.key,
    required this.destinos,
    required this.atual,
    required this.aoIr,
    this.lateral = false,
    this.comRotulos = true,
    this.topo,
  });

  final List<Destino> destinos;

  /// Position of the open place, or -1 when it is not one of these.
  final int atual;
  final ValueChanged<int> aoIr;
  final bool lateral;

  /// Only for the side panel: whether there is room for the names.
  final bool comRotulos;
  final Widget? topo;

  @override
  Widget build(BuildContext context) {
    final cores = context.cores;
    final raio = BorderRadius.circular(lateral ? 28 : 34);
    final itens = [
      for (final (i, d) in destinos.indexed)
        _Item(
          destino: d,
          ativo: i == atual,
          aoTocar: () => aoIr(i),
          deitado: lateral && comRotulos,
          comRotulo: !lateral,
        ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: raio,
        boxShadow: [
          BoxShadow(
            color: cores.sombra,
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: raio,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Material(
            color: cores.superficie.withValues(alpha: lateral ? 1 : 0.8),
            shape: RoundedRectangleBorder(
              borderRadius: raio,
              side: BorderSide(color: cores.borda.withValues(alpha: 0.7)),
            ),
            child: lateral
                ? SizedBox(
                    width: comRotulos ? 224 : 76,
                    child: ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        if (topo case final topo?) ...[
                          topo,
                          const SizedBox(height: 16),
                        ],
                        for (final item in itens)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: item,
                          ),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.all(6),
                    child: Row(
                      children: [for (final i in itens) Expanded(child: i)],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.destino,
    required this.ativo,
    required this.aoTocar,
    required this.deitado,
    required this.comRotulo,
  });

  final Destino destino;
  final bool ativo;
  final VoidCallback aoTocar;
  final bool deitado;
  final bool comRotulo;

  @override
  Widget build(BuildContext context) {
    final cores = context.cores;
    final cor = ativo ? cores.sobreDestaque : cores.textoSuave;
    final icone = Badge(
      isLabelVisible: destino.avisos > 0,
      label: Text('${destino.avisos}'),
      child: Icon(
        ativo ? destino.iconeAtivo : destino.icone,
        color: cor,
        size: 24,
      ),
    );
    final estilo = TextStyle(
      fontSize: deitado ? 15 : 11.5,
      fontWeight: ativo ? FontWeight.w600 : FontWeight.w500,
      color: cor,
    );
    final raio = BorderRadius.circular(deitado ? 18 : 28);

    final conteudo = Semantics(
      button: true,
      selected: ativo,
      child: InkWell(
        onTap: aoTocar,
        borderRadius: raio,
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 52),
          padding: EdgeInsets.symmetric(
            horizontal: deitado ? 14 : 4,
            vertical: deitado ? 0 : 7,
          ),
          decoration: BoxDecoration(
            color: cores.destaque.withValues(alpha: ativo ? 1 : 0),
            borderRadius: raio,
          ),
          child: deitado
              ? Row(
                  children: [
                    icone,
                    const SizedBox(width: 14),
                    Expanded(child: Text(destino.rotulo, style: estilo)),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    icone,
                    if (comRotulo) ...[
                      const SizedBox(height: 2),
                      Text(
                        destino.rotulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: estilo,
                        textScaler: MediaQuery.textScalerOf(context)
                            .clamp(maxScaleFactor: 1.2),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
    return deitado || comRotulo
        ? conteudo
        : Tooltip(message: destino.rotulo, child: conteudo);
  }
}
