import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/app.dart';
import 'package:inventory_management/services/services.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

/// Pumps the real app, wired to in-memory fakes. Without [home], it starts at
/// the screen that matches the session of [auth].
Future<void> pumpApp(
  WidgetTester tester, {
  Widget? home,
  FakeAuthRepository? auth,
  InMemoryUserRepository? users,
  InMemoryProductRepository? products,
  CompartilharArquivo? compartilhar,
}) async {
  // A phone-sized, tall viewport so long forms fit without scrolling.
  tester.view.physicalSize = const Size(430, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    Services(
      auth: auth ?? FakeAuthRepository(),
      users: users ?? InMemoryUserRepository(),
      products: products ?? InMemoryProductRepository(),
      compartilhar: compartilhar ?? (_, __) async {},
      child: InventoryApp(home: home),
    ),
  );
  await tester.pumpAndSettle();
}

extension Atalhos on WidgetTester {
  Future<void> tocar(Finder finder) async {
    await tap(finder);
    await pumpAndSettle();
  }
}
