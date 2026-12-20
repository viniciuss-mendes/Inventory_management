import 'package:material_ui/material_ui.dart';

import '../models/produto.dart';

/// Dark palette of the app: slate surfaces with a blue accent.
///
/// [positivo], [alerta] and [critico] only ever mean a status, and always come
/// with an icon and a label, never color alone.
abstract final class AppColors {
  static const fundo = Color(0xFF0B0F15);
  static const superficie = Color(0xFF141A23);
  static const superficieAlta = Color(0xFF1D2530);
  static const borda = Color(0xFF2A3441);
  static const texto = Color(0xFFE8EDF4);
  static const textoSuave = Color(0xFF9BA8B9);
  static const destaque = Color(0xFF7CA9FF);
  static const sobreDestaque = Color(0xFF06183A);
  static const positivo = Color(0xFF4CC38A);
  static const alerta = Color(0xFFF2B347);
  static const critico = Color(0xFFFF8080);

  // Chart series. Checked for contrast and color blindness on [superficie].
  static const serieEntrada = Color(0xFF3987E5);
  static const serieSaida = Color(0xFFD95926);
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.destaque,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.destaque,
    onPrimary: AppColors.sobreDestaque,
    secondaryContainer: const Color(0xFF24385F),
    onSecondaryContainer: AppColors.texto,
    surface: AppColors.fundo,
    onSurface: AppColors.texto,
    onSurfaceVariant: AppColors.textoSuave,
    surfaceContainerLow: AppColors.superficie,
    surfaceContainer: AppColors.superficie,
    surfaceContainerHigh: AppColors.superficieAlta,
    surfaceContainerHighest: AppColors.superficieAlta,
    outline: const Color(0xFF6B7889),
    outlineVariant: AppColors.borda,
    error: AppColors.critico,
    onError: const Color(0xFF3A0608),
  );
  final raio = BorderRadius.circular(14);
  final base = ThemeData(colorScheme: scheme);
  final textoDeBotao = base.textTheme.titleMedium?.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.fundo,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.fundo,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.superficie,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borda),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.borda, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.superficie,
      border: OutlineInputBorder(borderRadius: raio),
      enabledBorder: OutlineInputBorder(
        borderRadius: raio,
        borderSide: const BorderSide(color: AppColors.borda),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: raio),
        textStyle: textoDeBotao,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: AppColors.texto,
        side: const BorderSide(color: AppColors.borda),
        shape: RoundedRectangleBorder(borderRadius: raio),
        textStyle: textoDeBotao,
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.superficie,
      height: 72,
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: AppColors.superficie,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.superficie,
      showDragHandle: true,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.superficieAlta,
      contentTextStyle: base.textTheme.bodyMedium,
    ),
  );
}

/// How each product status looks.
extension AparenciaDaSituacao on SituacaoProduto {
  String get label => switch (this) {
        SituacaoProduto.vencido => 'Vencido',
        SituacaoProduto.semEstoque => 'Sem estoque',
        SituacaoProduto.vencendo => 'Vence em breve',
        SituacaoProduto.baixo => 'Estoque baixo',
        SituacaoProduto.normal => 'Em dia',
      };

  Color get cor => switch (this) {
        SituacaoProduto.vencido ||
        SituacaoProduto.semEstoque =>
          AppColors.critico,
        SituacaoProduto.vencendo || SituacaoProduto.baixo => AppColors.alerta,
        SituacaoProduto.normal => AppColors.positivo,
      };

  IconData get icone => switch (this) {
        SituacaoProduto.vencido => Icons.event_busy,
        SituacaoProduto.semEstoque => Icons.remove_shopping_cart_outlined,
        SituacaoProduto.vencendo => Icons.schedule,
        SituacaoProduto.baixo => Icons.trending_down,
        SituacaoProduto.normal => Icons.check_circle_outline,
      };
}
