import 'package:flutter/widgets.dart';

import '../repositories/auth_repository.dart';
import '../repositories/product_repository.dart';
import '../repositories/user_repository.dart';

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
