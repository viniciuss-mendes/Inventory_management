import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/espaco.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import 'estados.dart';
import 'foto.dart';

/// The invitations that [usuario] received, ready to accept or decline. Takes
/// no room when there are none.
class ConvitesRecebidos extends StatefulWidget {
  const ConvitesRecebidos(this.usuario, {super.key});

  final AppUser usuario;

  @override
  State<ConvitesRecebidos> createState() => _ConvitesRecebidosState();
}

class _ConvitesRecebidosState extends State<ConvitesRecebidos> {
  late final Stream<List<Convite>> _convites;
  String? _ocupado;

  @override
  void initState() {
    super.initState();
    _convites =
        Services.read(context).espacos.watchConvitesPara(widget.usuario.email);
  }

  Future<void> _responder(Convite convite, {required bool aceitar}) async {
    if (_ocupado != null) return;
    final services = Services.read(context);
    setState(() => _ocupado = convite.id);
    try {
      if (aceitar) {
        await services.espacos.aceitar(convite, widget.usuario);
        services.preferencias.espaco = convite.espacoId;
      } else {
        await services.espacos.descartar(convite);
      }
    } on ConviteException catch (e) {
      if (mounted) mostrarAviso(context, e.falha.mensagem);
    } on Exception {
      if (mounted) {
        mostrarAviso(context, 'Não foi possível. Verifique sua conexão.');
      }
    } finally {
      if (mounted) setState(() => _ocupado = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Convite>>(
      stream: _convites,
      builder: (context, snapshot) => Column(
        children: [
          for (final c in snapshot.data ?? const <Convite>[])
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _cartao(c),
            ),
        ],
      ),
    );
  }

  Widget _cartao(Convite c) {
    final livre = _ocupado == null;
    return Vitrine(
      raio: 28,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Foto(
                  c.tipo == TipoDeEspaco.casa ? 'cesta' : 'caixa',
                  tamanho: 72,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Convite para ${c.espacoNome}',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(color: Cores.sobreVitrine),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${c.autorNome} chamou você como '
                        '${c.papel.label.toLowerCase()}. Vale até '
                        '${formatarData(c.expiraEm)}.',
                        style: const TextStyle(color: Cores.sobreVitrineSuave),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Cores.sobreVitrine,
                  ),
                  onPressed: livre ? () => _responder(c, aceitar: false) : null,
                  child: const Text('Recusar'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Cores.etiqueta,
                    foregroundColor: Cores.sobreEtiqueta,
                    minimumSize: const Size(64, 48),
                  ),
                  onPressed: livre ? () => _responder(c, aceitar: true) : null,
                  child: const Text('Aceitar convite'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
