import 'package:material_ui/material_ui.dart';

import '../models/produto.dart';

/// Colors of the app, in a light and a dark version: bottle green on a cool
/// off-white, with the yellow of a price tag as accent.
///
/// [positivo], [alerta] and [critico] only ever mean a status, and always come
/// with an icon and a label, never color alone.
class Cores extends ThemeExtension<Cores> {
  const Cores._({
    required this.fundo,
    required this.superficie,
    required this.superficieAlta,
    required this.borda,
    required this.texto,
    required this.textoSuave,
    required this.destaque,
    required this.sobreDestaque,
    required this.positivo,
    required this.alerta,
    required this.critico,
    required this.serieEntrada,
    required this.serieSaida,
    required this.sombra,
  });

  final Color fundo;
  final Color superficie;
  final Color superficieAlta;
  final Color borda;
  final Color texto;
  final Color textoSuave;
  final Color destaque;
  final Color sobreDestaque;
  final Color positivo;
  final Color alerta;
  final Color critico;

  /// Chart series. Checked for contrast and color blindness on [superficie].
  final Color serieEntrada;
  final Color serieSaida;
  final Color sombra;

  /// The panels behind the floating items look the same in both themes.
  static const vitrine = Color(0xFF0B3D2E);
  static const vitrineClara = Color(0xFF14624A);
  static const sobreVitrine = Color(0xFFF2F7F1);
  static const sobreVitrineSuave = Color(0xFFB9D3C5);
  static const etiqueta = Color(0xFFFFCB3D);
  static const sobreEtiqueta = Color(0xFF2B2000);

  static const claras = Cores._(
    fundo: Color(0xFFF1F4EF),
    superficie: Color(0xFFFFFFFF),
    superficieAlta: Color(0xFFE6ECE4),
    borda: Color(0xFFD9E1D6),
    texto: Color(0xFF12201A),
    textoSuave: Color(0xFF526058),
    destaque: Color(0xFF0B5D43),
    sobreDestaque: Color(0xFFFFFFFF),
    positivo: Color(0xFF1B7F4D),
    alerta: Color(0xFFA85600),
    critico: Color(0xFFC2272D),
    serieEntrada: Color(0xFF0E8F63),
    serieSaida: Color(0xFFD9730D),
    sombra: Color(0x1F0B3D2E),
  );

  static const escuras = Cores._(
    fundo: Color(0xFF0B120F),
    superficie: Color(0xFF141E19),
    superficieAlta: Color(0xFF1F2C25),
    borda: Color(0xFF2A3A32),
    texto: Color(0xFFEAF2EC),
    textoSuave: Color(0xFFA0B1A7),
    destaque: Color(0xFF74DDAE),
    sobreDestaque: Color(0xFF03261A),
    positivo: Color(0xFF5BD394),
    alerta: Color(0xFFF5B04A),
    critico: Color(0xFFFF8A85),
    serieEntrada: Color(0xFF1FA774),
    serieSaida: Color(0xFFD9730D),
    sombra: Color(0x66000000),
  );

  @override
  Cores copyWith() => this;

  @override
  Cores lerp(Cores? outras, double t) =>
      outras == null || t < 0.5 ? this : outras;
}

extension CoresDoTema on BuildContext {
  Cores get cores => Theme.of(this).extension<Cores>()!;

  /// Secondary text: captions, hints and details.
  TextStyle get textoSuave =>
      TextStyle(fontSize: 13.5, height: 1.35, color: cores.textoSuave);
}

/// Family of titles and key numbers.
const fonteDeTitulo = 'Red Hat Display';
const _fonteDeTexto = 'Red Hat Text';

/// Figures with the same width, so columns of numbers line up.
const numerosAlinhados = [FontFeature.tabularFigures()];

ThemeData buildAppTheme(Brightness brilho) {
  final escuro = brilho == Brightness.dark;
  final cores = escuro ? Cores.escuras : Cores.claras;
  final scheme = ColorScheme.fromSeed(
    seedColor: cores.destaque,
    brightness: brilho,
  ).copyWith(
    primary: cores.destaque,
    onPrimary: cores.sobreDestaque,
    secondaryContainer:
        escuro ? const Color(0xFF1D4636) : const Color(0xFFCDE8DA),
    onSecondaryContainer: cores.texto,
    surface: cores.fundo,
    onSurface: cores.texto,
    onSurfaceVariant: cores.textoSuave,
    surfaceContainerLowest: cores.superficie,
    surfaceContainerLow: cores.superficie,
    surfaceContainer: cores.superficie,
    surfaceContainerHigh: cores.superficie,
    surfaceContainerHighest: cores.superficieAlta,
    outline: escuro ? const Color(0xFF6C7F74) : const Color(0xFF76857B),
    outlineVariant: cores.borda,
    error: cores.critico,
    onError: escuro ? const Color(0xFF3A0608) : Colors.white,
    surfaceTint: Colors.transparent,
  );
  final base = ThemeData(colorScheme: scheme, fontFamily: _fonteDeTexto);
  TextStyle titulo(TextStyle? estilo, double tamanho) => estilo!.copyWith(
        fontFamily: fonteDeTitulo,
        fontSize: tamanho,
        height: 1.15,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      );
  // The default spacing is meant for another font.
  TextStyle? justo(TextStyle? estilo) => estilo?.copyWith(letterSpacing: 0);
  final textos = base.textTheme.copyWith(
    titleSmall: justo(base.textTheme.titleSmall),
    bodyLarge: justo(base.textTheme.bodyLarge),
    bodyMedium: justo(base.textTheme.bodyMedium),
    bodySmall: justo(base.textTheme.bodySmall),
    labelLarge: justo(base.textTheme.labelLarge),
    labelMedium: justo(base.textTheme.labelMedium),
    labelSmall: justo(base.textTheme.labelSmall),
    displaySmall: titulo(base.textTheme.displaySmall, 40),
    headlineMedium: titulo(base.textTheme.headlineMedium, 32),
    headlineSmall: titulo(base.textTheme.headlineSmall, 26),
    titleLarge: titulo(base.textTheme.titleLarge, 22),
    titleMedium: titulo(base.textTheme.titleMedium, 18).copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
    ),
  );
  const textoDeBotao = TextStyle(
    fontFamily: _fonteDeTexto,
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
  const pilula = StadiumBorder();
  final campo = BorderRadius.circular(18);

  return base.copyWith(
    extensions: [cores],
    textTheme: textos,
    scaffoldBackgroundColor: cores.fundo,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: cores.fundo,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textos.headlineSmall?.copyWith(color: cores.texto),
    ),
    cardTheme: CardThemeData(
      color: cores.superficie,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    dividerTheme: DividerThemeData(color: cores.borda, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cores.superficie,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(borderRadius: campo),
      enabledBorder: OutlineInputBorder(
        borderRadius: campo,
        borderSide: BorderSide(color: cores.borda),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 54),
        shape: pilula,
        textStyle: textoDeBotao,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 54),
        foregroundColor: cores.texto,
        side: BorderSide(color: cores.borda, width: 1.4),
        shape: pilula,
        textStyle: textoDeBotao,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style:
          TextButton.styleFrom(textStyle: textoDeBotao.copyWith(fontSize: 15)),
    ),
    chipTheme: ChipThemeData(
      shape: pilula,
      side: BorderSide(color: cores.borda),
      backgroundColor: cores.superficie,
      selectedColor: cores.destaque,
      checkmarkColor: cores.sobreDestaque,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      labelStyle: TextStyle(
        fontFamily: _fonteDeTexto,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: WidgetStateColor.resolveWith(
          (estados) => estados.contains(WidgetState.selected)
              ? cores.sobreDestaque
              : cores.texto,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: cores.superficie,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cores.superficie,
      titleTextStyle: textos.titleLarge?.copyWith(color: cores.texto),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: cores.superficie,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Cores.etiqueta,
      foregroundColor: Cores.sobreEtiqueta,
      shape: pilula,
      extendedTextStyle: textoDeBotao,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF12201A),
      actionTextColor: Cores.etiqueta,
      contentTextStyle: base.textTheme.bodyMedium?.copyWith(
        color: Colors.white,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}

/// How each product status looks.
extension AparenciaDaSituacao on SituacaoProduto {
  String get label => switch (this) {
        SituacaoProduto.vencido => 'Vencido',
        SituacaoProduto.semEstoque => 'Acabou',
        SituacaoProduto.vencendo => 'Vence em breve',
        SituacaoProduto.baixo => 'Acabando',
        SituacaoProduto.normal => 'Em dia',
      };

  Color cor(Cores cores) => switch (this) {
        SituacaoProduto.vencido || SituacaoProduto.semEstoque => cores.critico,
        SituacaoProduto.vencendo || SituacaoProduto.baixo => cores.alerta,
        SituacaoProduto.normal => cores.positivo,
      };

  IconData get icone => switch (this) {
        SituacaoProduto.vencido => Icons.event_busy,
        SituacaoProduto.semEstoque => Icons.remove_shopping_cart_outlined,
        SituacaoProduto.vencendo => Icons.schedule,
        SituacaoProduto.baixo => Icons.trending_down,
        SituacaoProduto.normal => Icons.check_circle_outline,
      };
}
