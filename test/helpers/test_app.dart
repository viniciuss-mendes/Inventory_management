import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/app.dart';
import 'package:inventory_management/services/services.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

/// Pumps [home] inside the real app, wired to in-memory fakes.
Future<void> pumpApp(
  WidgetTester tester,
  Widget home, {
  FakeAuthRepository? auth,
  InMemoryUserRepository? users,
  InMemoryProductRepository? products,
}) async {
  // A phone-sized, tall viewport so long forms fit without scrolling.
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    Services(
      auth: auth ?? FakeAuthRepository(),
      users: users ?? InMemoryUserRepository(),
      products: products ?? InMemoryProductRepository(),
      child: InventoryApp(home: home),
    ),
  );
  await tester.pumpAndSettle();
}
