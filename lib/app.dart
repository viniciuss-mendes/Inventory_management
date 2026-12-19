import 'package:material_ui/material_ui.dart';

import 'pages/pagina_login.dart';

/// Root widget of the app. Expects a `Services` widget above it.
class InventoryApp extends StatelessWidget {
  const InventoryApp({super.key, this.home});

  /// Screen shown first. Defaults to the login screen.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'inVentory',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        scaffoldBackgroundColor: Colors.grey.shade200,
      ),
      home: home ?? const PaginaLogin(),
    );
  }
}
