import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Centered icon, title and hint for empty, error and blocked states.
class EstadoVazio extends StatelessWidget {
  const EstadoVazio({
    super.key,
    required this.icone,
    required this.titulo,
    this.mensagem,
    this.acao,
  });

  const EstadoVazio.erro({super.key})
      : icone = Icons.cloud_off,
        titulo = 'Não foi possível carregar',
        mensagem = 'Verifique sua conexão. Se continuar, feche e abra o app.',
        acao = null;

  final IconData icone;
  final String titulo;
  final String? mensagem;
  final Widget? acao;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.superficieAlta,
              child: Icon(icone, size: 34, color: AppColors.textoSuave),
            ),
            const SizedBox(height: 20),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (mensagem case final mensagem?) ...[
              const SizedBox(height: 8),
              Text(
                mensagem,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textoSuave),
              ),
            ],
            if (acao case final acao?) ...[const SizedBox(height: 24), acao],
          ],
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
  });

  final Stream<T> stream;
  final Widget Function(BuildContext context, T dados) builder;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<T>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return const EstadoVazio.erro();
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        return builder(context, snapshot.data as T);
      },
    );
  }
}

/// Shows a short message at the bottom, replacing the current one.
void mostrarAviso(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mensagem)));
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
          style: TextButton.styleFrom(foregroundColor: AppColors.critico),
          onPressed: () => Navigator.pop(context, true),
          child: Text(acao),
        ),
      ],
    ),
  );
  return resposta ?? false;
}
