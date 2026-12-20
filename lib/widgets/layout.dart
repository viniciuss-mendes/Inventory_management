import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// From this width on, the app uses a side rail and several columns.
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
        return ListView(
          padding: EdgeInsets.fromLTRB(lado, topo, lado, 32),
          children: children,
        );
      },
    );
  }
}
