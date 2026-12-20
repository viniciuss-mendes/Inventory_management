import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'foto.dart';
import 'layout.dart';

/// Title and hint for empty and error states, under a floating picture or an
/// icon.
class EstadoVazio extends StatelessWidget {
  const EstadoVazio({
    super.key,
    this.imagem,
    this.icone,
    required this.titulo,
    this.mensagem,
    this.acao,
  });

  const EstadoVazio.erro({super.key, this.acao})
      : imagem = null,
        icone = Icons.cloud_off,
        titulo = 'Não foi possível carregar',
        mensagem = 'Verifique sua conexão. Se continuar, feche e abra o app.';

  /// From the catalog.
  final String? imagem;
  final IconData? icone;
  final String titulo;
  final String? mensagem;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    final cores = context.cores;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (imagem case final imagem?)
                SizedBox(
                  width: 190,
                  height: 190,
                  child: CenaFlutuante([
                    ItemFlutuante(imagem, Alignment.center, tamanho: 150),
                  ]),
                )
              else if (icone case final icone?)
                CircleAvatar(
                  radius: 36,
                  backgroundColor: cores.superficieAlta,
                  child: Icon(icone, size: 34, color: cores.textoSuave),
                ),
              const SizedBox(height: 16),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (mensagem case final mensagem?) ...[
                const SizedBox(height: 8),
                Text(
                  mensagem,
                  textAlign: TextAlign.center,
                  style: context.textoSuave.copyWith(fontSize: 15),
                ),
              ],
              if (acao case final acao?) ...[const SizedBox(height: 24), acao],
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders the loading and error states of a stream, and [builder] otherwise.
class ConteudoDeStream<T> extends StatelessWidget {
  const ConteudoDeStream({
    super.key,
    required this.stream,
    required this.builder,
    this.acaoNoErro,
  });

  final Stream<T> stream;
  final Widget Function(BuildContext context, T dados) builder;
  final Widget? acaoNoErro;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<T>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return EstadoVazio.erro(acao: acaoNoErro);
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        return builder(context, snapshot.data as T);
      },
    );
  }
}

/// Shows a short message at the bottom, replacing the current one.
void mostrarAviso(
  BuildContext context,
  String mensagem, {
  SnackBarAction? acao,
}) {
  final amplo = MediaQuery.sizeOf(context).width >= larguraAmpla;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(mensagem),
        action: acao,
        persist: false,
        width: amplo ? 480 : null,
        duration: const Duration(seconds: 4),
      ),
    );
}

/// Asks before doing something that cannot be undone.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensagem,
  required String acao,
}) async {
  final resposta = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: context.cores.critico),
          onPressed: () => Navigator.pop(context, true),
          child: Text(acao),
        ),
      ],
    ),
  );
  return resposta ?? false;
}
