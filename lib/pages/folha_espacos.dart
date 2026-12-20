import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/espaco.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/convites.dart';
import '../widgets/foto.dart';
import 'pagina_novo_espaco.dart';

/// Picture that stands for each kind of space.
String imagemDoEspaco(TipoDeEspaco tipo) => switch (tipo) {
      TipoDeEspaco.casa => 'cesta',
      TipoDeEspaco.negocio => 'caixa',
    };

/// Shows the open space and leads to the other ones.
class BotaoDeEspaco extends StatelessWidget {
  const BotaoDeEspaco({
    super.key,
    required this.espaco,
    required this.aoTocar,
    this.compacto = false,
  });

  final Espaco espaco;
  final VoidCallback aoTocar;

  /// Only the picture, without the name.
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final foto = Foto(imagemDoEspaco(espaco.tipo), tamanho: 36);
    return Tooltip(
      message: 'Trocar de espaço',
      child: Material(
        color: context.cores.superficieAlta,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: compacto
                ? foto
                : Row(
                    children: [
                      foto,
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          espaco.nome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(Icons.unfold_more, size: 20),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Lists the spaces of [usuario] and the invitations received.
Future<void> mostrarFolhaDeEspacos(
  BuildContext context, {
  required AppUser usuario,
  required List<Espaco> espacos,
  required Espaco atual,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
            child: Text(
              'Seus espaços',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          ConvitesRecebidos(usuario),
          for (final e in espacos)
            _Linha(
              espaco: e,
              atual: e.id == atual.id,
              aoTocar: () {
                final preferencias = Services.read(context).preferencias;
                Navigator.of(context).popUntil((rota) => rota.isFirst);
                preferencias.espaco = e.id;
              },
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute<void>(
                builder: (_) => PaginaNovoEspaco(usuario: usuario),
              ),
            ),
            icon: const Icon(Icons.add),
            label: const Text('Criar outro espaço'),
          ),
        ],
      ),
    ),
  );
}

class _Linha extends StatelessWidget {
  const _Linha({
    required this.espaco,
    required this.atual,
    required this.aoTocar,
  });

  final Espaco espaco;
  final bool atual;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = context.cores;
    final pessoas = espaco.membros.length;
    return Semantics(
      selected: atual,
      button: true,
      child: Material(
        color: atual ? cores.superficieAlta : Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Foto(imagemDoEspaco(espaco.tipo), tamanho: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        espaco.nome,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${espaco.tipo.label} · '
                        '${pessoas == 1 ? 'só você' : '$pessoas pessoas'}',
                        style: context.textoSuave,
                      ),
                    ],
                  ),
                ),
                PilhaDeAvatares(espaco.membros),
                if (atual) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.check, color: cores.destaque),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
