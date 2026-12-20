import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// From this width on, the app uses a side panel and several columns.
const larguraAmpla = 900.0;

/// A scrolling list whose content stays at a readable width. The margins are
/// part of the list, so it also scrolls from the sides.
class ListaCentralizada extends StatelessWidget {
  const ListaCentralizada({
    super.key,
    required this.children,
    this.larguraMaxima = 720,
    this.topo = 4,
  });

  final List<Widget> children;
  final double larguraMaxima;
  final double topo;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limites) {
        final lado =
            math.max(16.0, (limites.maxWidth - larguraMaxima) / 2).toDouble();
        // The floating bar counts as padding at the bottom.
        final base = MediaQuery.paddingOf(context).bottom;
        return ListView(
          padding: EdgeInsets.fromLTRB(lado, topo, lado, 32 + base),
          children: children,
        );
      },
    );
  }
}

/// Two columns when there is room, one below the other otherwise.
class DuasColunas extends StatelessWidget {
  const DuasColunas({
    super.key,
    required this.primeira,
    required this.segunda,
    this.larguraMinima = 760,
  });

  final List<Widget> primeira;
  final List<Widget> segunda;
  final double larguraMinima;

  @override
  Widget build(BuildContext context) {
    Widget coluna(List<Widget> filhos) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: filhos,
        );
    return LayoutBuilder(
      builder: (context, limites) => limites.maxWidth < larguraMinima
          ? coluna([...primeira, ...segunda])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 24,
              children: [
                Expanded(child: coluna(primeira)),
                Expanded(child: coluna(segunda)),
              ],
            ),
    );
  }
}
