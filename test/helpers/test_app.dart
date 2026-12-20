import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/app.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/espaco.dart';
import 'package:inventory_management/pages/pagina_principal.dart';
import 'package:inventory_management/repositories/catalogo_repository.dart';
import 'package:inventory_management/services/leitor_de_foto.dart';
import 'package:inventory_management/services/ouvinte.dart';
import 'package:inventory_management/services/preferencias.dart';
import 'package:inventory_management/services/services.dart';
import 'package:inventory_management/services/sessao.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

/// A message handed to the email app.
typedef Mensagem = ({String para, String assunto, String texto});

/// Pumps the real app, wired to in-memory fakes. Without [home], it starts at
/// the screen that matches the session of [auth].
Future<void> pumpApp(
  WidgetTester tester, {
  Widget? home,
  FakeAuthRepository? auth,
  InMemoryUserRepository? users,
  InMemoryEspacoRepository? espacos,
  InMemoryProductRepository? products,
  InMemoryListaRepository? lista,
  CompartilharArquivo? compartilhar,
  List<Mensagem>? enviadas,
  CatalogoRepository? catalogo,
  Ouvinte? ouvinte,
  LerCodigo? escanear,
  LerFoto? lerFoto,
}) async {
  // A phone-sized, tall viewport so long forms fit without scrolling.
  prepararTela(tester, const Size(430, 1800));

  final estoque = products ?? InMemoryProductRepository();
  final compras = lista ?? InMemoryListaRepository();
  await tester.pumpWidget(
    Services(
      auth: auth ?? FakeAuthRepository(),
      users: users ?? InMemoryUserRepository(),
      espacos: espacos ?? InMemoryEspacoRepository([casa]),
      estoqueDe: (_) => estoque,
      listaDe: (_) => compras,
      preferencias: Preferencias(),
      catalogo: catalogo ?? catalogoDeTeste(),
      ouvinte: ouvinte,
      escanear: escanear ?? (_) async => null,
      lerFoto: lerFoto ?? (_) async => null,
      compartilhar: compartilhar ?? (_, __) async {},
      enviar: ({required para, required assunto, required texto}) async =>
          enviadas?.add((para: para, assunto: assunto, texto: texto)),
      child: InventoryApp(home: home),
    ),
  );
  await tester.pumpAndSettle();
}

/// Sets the size of the window and holds the floating pictures still.
void prepararTela(WidgetTester tester, Size tela) {
  tester.view.physicalSize = tela;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.view.reset);
  addTearDown(
    tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
  );
}

/// [construir] with [usuario] inside [espaco], as after signing in.
Widget naSessao(
  Widget Function(Sessao sessao) construir, {
  AppUser usuario = ana,
  Espaco? espaco,
}) =>
    Builder(
      builder: (context) =>
          construir(Sessao.abrir(context, usuario, espaco ?? casa)),
    );

/// The main screen of [espaco].
Widget principal({AppUser usuario = ana, Espaco? espaco}) => naSessao(
      (sessao) => PaginaPrincipal(sessao: sessao, espacos: [sessao.espaco]),
      usuario: usuario,
      espaco: espaco,
    );

extension Atalhos on WidgetTester {
  Future<void> tocar(Finder finder) async {
    await tap(finder);
    await pumpAndSettle();
  }

  Future<void> preencher(Map<String, String> campos) async {
    for (final MapEntry(:key, :value) in campos.entries) {
      await enterText(find.byKey(Key(key)), value);
    }
    await pumpAndSettle();
  }
}
