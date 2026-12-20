import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/espaco.dart';
import '../pages/pagina_scanner.dart';
import '../repositories/auth_repository.dart';
import '../repositories/catalogo_repository.dart';
import '../repositories/espaco_repository.dart';
import '../repositories/lista_repository.dart';
import '../repositories/product_repository.dart';
import '../repositories/user_repository.dart';
import 'leitor_de_foto.dart';
import 'ouvinte.dart';
import 'preferencias.dart';

/// Hands a text file to the system share sheet.
typedef CompartilharArquivo = Future<void> Function(
  String nomeDoArquivo,
  String conteudo,
);

/// Opens the email app with a message ready to be sent.
typedef EnviarMensagem = Future<void> Function({
  required String para,
  required String assunto,
  required String texto,
});

/// Reads a barcode or QR code. Completes with null when the user gives up.
typedef LerCodigo = Future<String?> Function(BuildContext context);

/// Makes the repositories available to every screen.
///
/// Production code uses [Services.firebase]. The demo and the tests build
/// [Services] with in-memory data and no camera, so no screen needs to know
/// about Firebase.
class Services extends InheritedWidget {
  const Services({
    super.key,
    required this.auth,
    required this.users,
    required this.espacos,
    required this.estoqueDe,
    required this.listaDe,
    required this.preferencias,
    required this.catalogo,
    this.ouvinte,
    this.compartilhar = _compartilharCsv,
    this.enviar = _enviarMensagem,
    this.escanear = abrirScanner,
    this.lerFoto = fotografarEmbalagem,
    required super.child,
  });

  factory Services.firebase({
    Key? key,
    required Preferencias preferencias,
    required Widget child,
  }) {
    return Services(
      key: key,
      auth: FirebaseAuthRepository(),
      users: FirestoreUserRepository(),
      espacos: FirestoreEspacoRepository(),
      estoqueDe: (espaco) => FirestoreProductRepository(
        espaco.id,
        diasDeAviso: espaco.tipo.diasDeAviso,
      ),
      listaDe: (espaco) => FirestoreListaRepository(espaco.id),
      preferencias: preferencias,
      catalogo: CatalogoRepository(),
      ouvinte: OuvinteDoAparelho(),
      child: child,
    );
  }

  final AuthRepository auth;
  final UserRepository users;
  final EspacoRepository espacos;

  /// The stock and the shopping list of a space.
  final ProductRepository Function(Espaco espaco) estoqueDe;
  final ListaRepository Function(Espaco espaco) listaDe;
  final Preferencias preferencias;

  /// Products that come registered with the app.
  final CatalogoRepository catalogo;

  /// Null where speech is not available.
  final Ouvinte? ouvinte;
  final CompartilharArquivo compartilhar;
  final EnviarMensagem enviar;
  final LerCodigo escanear;
  final LerFoto lerFoto;

  static Future<String?> abrirScanner(BuildContext context) =>
      Navigator.push<String>(
        context,
        MaterialPageRoute(builder: (_) => const PaginaScanner()),
      );

  static Future<void> _compartilharCsv(String nome, String conteudo) async {
    final arquivo = XFile.fromData(utf8.encode(conteudo), mimeType: 'text/csv');
    await SharePlus.instance.share(
      ShareParams(files: [arquivo], fileNameOverrides: [nome]),
    );
  }

  /// Falls back to the share sheet on devices without an email app.
  static Future<void> _enviarMensagem({
    required String para,
    required String assunto,
    required String texto,
  }) async {
    final email = Uri.parse(
      'mailto:${Uri.encodeComponent(para)}'
      '?subject=${Uri.encodeComponent(assunto)}'
      '&body=${Uri.encodeComponent(texto)}',
    );
    if (await launchUrl(email)) return;
    await SharePlus.instance.share(ShareParams(text: texto, subject: assunto));
  }

  /// Looks up the services and rebuilds the caller if they change.
  static Services of(BuildContext context) {
    final services = context.dependOnInheritedWidgetOfExactType<Services>();
    assert(services != null, 'No Services found above this widget.');
    return services!;
  }

  /// Looks up the services without subscribing to changes. Safe in `initState`.
  static Services read(BuildContext context) {
    final services = context.getInheritedWidgetOfExactType<Services>();
    assert(services != null, 'No Services found above this widget.');
    return services!;
  }

  @override
  bool updateShouldNotify(Services oldWidget) {
    return auth != oldWidget.auth ||
        users != oldWidget.users ||
        espacos != oldWidget.espacos;
  }
}
