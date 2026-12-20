import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'demo/demo_app.dart';
import 'demo/leitor_demo.dart';
import 'repositories/catalogo_repository.dart';
import 'services/ouvinte.dart';

/// Starts the app with fictional data in memory, without Firebase. This is what
/// is published on the web.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // On the web, screen readers would otherwise have to find a hidden button.
  SemanticsBinding.instance.ensureSemantics();
  prepararLeitorDaDemo();
  runApp(
    DemoApp(catalogo: CatalogoRepository(), ouvinte: OuvinteDoAparelho()),
  );
}
