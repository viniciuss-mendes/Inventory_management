import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/espaco.dart';
import '../models/vocabulario.dart';
import '../repositories/lista_repository.dart';
import '../repositories/product_repository.dart';
import 'services.dart';

/// Who is using the app and the space that is open.
class Sessao {
  const Sessao({
    required this.usuario,
    required this.espaco,
    required this.estoque,
    required this.lista,
  });

  factory Sessao.abrir(BuildContext context, AppUser usuario, Espaco espaco) {
    final services = Services.read(context);
    return Sessao(
      usuario: usuario,
      espaco: espaco,
      estoque: services.estoqueDe(espaco),
      lista: services.listaDe(espaco),
    );
  }

  final AppUser usuario;
  final Espaco espaco;
  final ProductRepository estoque;
  final ListaRepository lista;

  Papel get papel => espaco.membro(usuario.id)?.papel ?? Papel.participante;

  Vocabulario get vocabulario => Vocabulario.de(espaco.tipo);

  /// The same session after something about the space changed.
  Sessao com(Espaco espaco) => Sessao(
        usuario: usuario,
        espaco: espaco,
        estoque: estoque,
        lista: lista,
      );
}
