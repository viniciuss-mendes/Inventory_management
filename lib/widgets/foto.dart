import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/catalogo.dart';
import '../models/item_do_catalogo.dart';
import '../models/produto.dart';
import '../theme/app_theme.dart';

/// Picture of an item: the photo of the product when there is one, or else a
/// picture from the catalog. Purely decorative: the name of the item is always
/// written next to it.
class Foto extends StatelessWidget {
  const Foto(
    this.imagem, {
    super.key,
    this.nome = '',
    this.reserva = '',
    required this.tamanho,
  });

  Foto.de(Produto produto, {Key? key, required double tamanho})
      : this(produto.imagem, nome: produto.nome, tamanho: tamanho, key: key);

  Foto.doCatalogo(ItemDoCatalogo item, {Key? key, required double tamanho})
      : this(
          item.imagemDoProduto,
          reserva: item.chave,
          tamanho: tamanho,
          key: key,
        );

  final String imagem;
  final String nome;

  /// Picture shown while the photo loads, or without a connection. The name
  /// decides when it is empty.
  final String reserva;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final pixels = tamanho * MediaQuery.devicePixelRatioOf(context);
    final foto = FotoDoProduto.ler(imagem);
    final desenho = Image.asset(
      Catalogo.arquivo(
        Catalogo.chave(foto == null ? imagem : reserva, nome: nome),
      ),
      width: tamanho,
      height: tamanho,
      // Decoded at the size it is shown, which saves memory in long lists.
      cacheWidth: math.min(512, pixels.ceil()),
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    if (foto == null) return desenho;
    return Image.network(
      foto.endereco(pixels <= 100 ? 100 : (pixels <= 200 ? 200 : 400)),
      width: tamanho,
      height: tamanho,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      errorBuilder: (_, __, ___) => desenho,
      frameBuilder: (_, imagem, quadro, __) => quadro == null
          ? desenho
          : ClipRRect(
              borderRadius: BorderRadius.circular(tamanho * 0.14),
              child: imagem,
            ),
    );
  }
}

/// Something that drifts over a scene. Positions go from -1 to 1.
class ItemFlutuante {
  const ItemFlutuante(
    this.imagem,
    this.posicao, {
    this.tamanho = 120,
    this.giro = 0,
    this.nome = '',
  });

  final String imagem;
  final Alignment posicao;
  final double tamanho;

  /// In radians.
  final double giro;
  final String nome;
}

/// Items that float up and down, each at its own pace, with the shadow they
/// cast. They stay still for people who turned animations off.
class CenaFlutuante extends StatefulWidget {
  const CenaFlutuante(this.itens, {super.key, this.escala = 1});

  final List<ItemFlutuante> itens;
  final double escala;

  @override
  State<CenaFlutuante> createState() => _CenaFlutuanteState();
}

class _CenaFlutuanteState extends State<CenaFlutuante>
    with SingleTickerProviderStateMixin {
  late final _tempo = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _tempo.stop();
    } else if (!_tempo.isAnimating) {
      _tempo.repeat();
    }
  }

  @override
  void dispose() {
    _tempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (i, item) in widget.itens.indexed)
                Align(
                  alignment: item.posicao,
                  child: _item(i, item),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i, ItemFlutuante item) {
    final tamanho = item.tamanho * widget.escala;
    // Whole numbers of turns, so the loop has no seam.
    final voltas = 4 + i % 3;
    final foto = Foto(item.imagem, nome: item.nome, tamanho: tamanho);
    return SizedBox(
      width: tamanho,
      height: tamanho * 1.12,
      child: AnimatedBuilder(
        animation: _tempo,
        child: foto,
        builder: (context, foto) {
          final fase = math.sin(_tempo.value * voltas * 2 * math.pi + i * 1.7);
          return Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                bottom: 0,
                child: _Sombra(tamanho * (0.62 - fase * 0.06)),
              ),
              Transform.translate(
                offset: Offset(0, -fase * tamanho * 0.045),
                child: Transform.rotate(
                  angle: item.giro + fase * 0.025,
                  child: foto,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Sombra extends StatelessWidget {
  const _Sombra(this.largura);

  final double largura;

  @override
  Widget build(BuildContext context) {
    // A round gradient, flattened by the box around it.
    return SizedBox(
      width: largura,
      height: largura * 0.2,
      child: const FittedBox(
        fit: BoxFit.fill,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [Color(0x52000000), Color(0x00000000)],
            ),
          ),
          child: SizedBox.square(dimension: 100),
        ),
      ),
    );
  }
}

/// Green panel that light falls on, behind the floating items.
class Vitrine extends StatelessWidget {
  const Vitrine({super.key, this.raio = 32, required this.child});

  final double raio;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(raio),
        color: Cores.vitrine,
        gradient: const RadialGradient(
          center: Alignment(0.55, -0.5),
          radius: 1.25,
          colors: [Color(0xFF1F7C5E), Cores.vitrineClara, Cores.vitrine],
          stops: [0, 0.35, 1],
        ),
      ),
      child: child,
    );
  }
}

/// Name and symbol of the app: things on two shelves.
class Marca extends StatelessWidget {
  const Marca({super.key, this.tamanho = 34, this.cor, this.comNome = true});

  final double tamanho;
  final Color? cor;
  final bool comNome;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(size: Size.square(tamanho), painter: const _Simbolo()),
        if (comNome) ...[
          SizedBox(width: tamanho * 0.3),
          Flexible(
            child: Text(
              'Prateleira',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: fonteDeTitulo,
                fontSize: tamanho * 0.66,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: cor ?? context.cores.texto,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Simbolo extends CustomPainter {
  const _Simbolo();

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 64;
    Paint tinta(Color cor) => Paint()..color = cor;
    void caixa(double x, double y, double l, double a, double r, Color cor) =>
        canvas.drawRRect(
          RRect.fromLTRBR(
            x * u,
            y * u,
            (x + l) * u,
            (y + a) * u,
            Radius.circular(r * u),
          ),
          tinta(cor),
        );
    caixa(0, 0, 64, 64, 17, Cores.vitrine);
    caixa(12, 29, 40, 4, 2, Cores.sobreVitrine);
    caixa(12, 50, 40, 4, 2, Cores.sobreVitrine);
    caixa(16, 13, 10, 16, 3, Cores.etiqueta);
    caixa(29, 18, 18, 11, 3, const Color(0xFF74DDAE));
    canvas.drawCircle(
      Offset(23 * u, 43 * u),
      7 * u,
      tinta(const Color(0xFFFF7A59)),
    );
    caixa(36, 37, 11, 13, 3, Cores.etiqueta);
  }

  @override
  bool shouldRepaint(_Simbolo antigo) => false;
}
