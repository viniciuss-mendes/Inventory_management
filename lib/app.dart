import 'package:material_ui/material_ui.dart';

import 'pages/portao_de_acesso.dart';
import 'theme/app_theme.dart';

/// Root widget of the app. Expects a `Services` widget above it.
class InventoryApp extends StatelessWidget {
  const InventoryApp({
    super.key,
    this.home,
    this.navigatorKey,
    this.builder,
  });

  /// Screen shown first. Defaults to the one that fits the current session.
  final Widget? home;
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Wraps every screen, for what has to stay visible on all of them.
  final TransitionBuilder? builder;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Inventory Management',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      navigatorKey: navigatorKey,
      builder: builder,
      home: home ?? const PortaoDeAcesso(),
    );
  }
}
