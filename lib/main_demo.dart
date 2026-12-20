import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart' show XFile;

import 'demo/demo_app.dart';

/// Starts the app with fictional data in memory, without Firebase. This is what
/// is published on the web.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _carregarFontes();
  // On the web, screen readers would otherwise have to find a hidden button.
  SemanticsBinding.instance.ensureSemantics();
  runApp(const DemoApp());
}

/// Flutter only brings the regular weight of Roboto to the web. These files are
/// in `web/fonts`, and not in the assets, because Android has its own.
Future<void> _carregarFontes() async {
  final roboto = FontLoader('Roboto');
  for (final peso in ['medium', 'bold']) {
    roboto.addFont(
      XFile('fonts/roboto-$peso.ttf').readAsBytes().then(ByteData.sublistView),
    );
  }
  try {
    await roboto.load();
  } catch (_) {
    // The browser then thickens the regular weight.
  }
}
