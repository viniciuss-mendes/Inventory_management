import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/preferencias.dart';
import 'services/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (_, preferencias) =
      await (Firebase.initializeApp(), Preferencias.carregar()).wait;

  runApp(
    Services.firebase(
      preferencias: preferencias,
      child: const InventoryApp(),
    ),
  );
}
