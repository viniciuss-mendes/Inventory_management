import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import '../repositories/auth_repository.dart';
import '../repositories/product_repository.dart';
import '../repositories/user_repository.dart';

/// Hands a text file to the system share sheet.
typedef CompartilharArquivo = Future<void> Function(
  String nomeDoArquivo,
  String conteudo,
);

/// Makes the repositories available to every screen.
///
/// Production code uses [Services.firebase]. Tests build [Services] directly
/// with in-memory fakes, so no screen needs to know about Firebase.
class Services extends InheritedWidget {
  const Services({
    super.key,
    required this.auth,
    required this.users,
    required this.products,
    this.compartilhar = _compartilharCsv,
    required super.child,
  });

  factory Services.firebase({Key? key, required Widget child}) {
    return Services(
      key: key,
      auth: FirebaseAuthRepository(),
      users: FirestoreUserRepository(),
      products: FirestoreProductRepository(),
      child: child,
    );
  }

  final AuthRepository auth;
  final UserRepository users;
  final ProductRepository products;
  final CompartilharArquivo compartilhar;

  static Future<void> _compartilharCsv(String nome, String conteudo) async {
    final arquivo = XFile.fromData(utf8.encode(conteudo), mimeType: 'text/csv');
    await SharePlus.instance.share(
      ShareParams(files: [arquivo], fileNameOverrides: [nome]),
    );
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
        products != oldWidget.products;
  }
}
