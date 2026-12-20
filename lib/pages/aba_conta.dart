import 'package:material_ui/material_ui.dart';

import '../repositories/auth_repository.dart';
import '../services/services.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/estados.dart';
import '../widgets/foto.dart';
import '../widgets/itens.dart';
import '../widgets/layout.dart';
import 'folha_espacos.dart';
import 'pagina_pessoas.dart';

/// Profile, the open space and the people in it, appearance and sign out.
class AbaConta extends StatelessWidget {
  const AbaConta({
    super.key,
    required this.sessao,
    required this.aoTrocarEspaco,
    required this.aoExportar,
  });

  final Sessao sessao;
  final VoidCallback aoTrocarEspaco;
  final VoidCallback aoExportar;

  Future<void> _trocarSenha(BuildContext context) async {
    final email = sessao.usuario.email;
    try {
      await Services.read(context).auth.sendPasswordReset(email);
      if (context.mounted) {
        mostrarAviso(context, 'Enviamos um link para $email');
      }
    } on AuthException catch (e) {
      if (context.mounted) mostrarAviso(context, e.failure.mensagem);
    }
  }

  Future<void> _sair(BuildContext context) async {
    final auth = Services.read(context).auth;
    final ok = await confirmar(
      context,
      titulo: 'Sair da conta?',
      mensagem: 'Você vai precisar entrar de novo neste aparelho.',
      acao: 'Sair',
    );
    if (ok) await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final espaco = sessao.espaco;
    final pessoas = espaco.membros.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Conta')),
      body: ListaCentralizada(
        topo: 8,
        children: [
          Row(
            children: [
              Avatar(sessao.usuario.name, raio: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sessao.usuario.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(sessao.usuario.email, style: context.textoSuave),
                  ],
                ),
              ),
            ],
          ),
          const TituloDeSecao('Espaço aberto'),
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Foto(imagemDoEspaco(espaco.tipo), tamanho: 64),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              espaco.nome,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${espaco.tipo.label} · ${sessao.papel.label}',
                              style: context.textoSuave,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.group_outlined),
                  title: Text(sessao.vocabulario.pessoas),
                  subtitle: Text(
                    pessoas == 1
                        ? 'Convide quem divide a tarefa com você'
                        : '$pessoas pessoas',
                  ),
                  trailing: PilhaDeAvatares(espaco.membros),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PaginaPessoas(sessao: sessao),
                    ),
                  ),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.swap_horiz),
                  title: const Text('Trocar ou criar espaço'),
                  onTap: aoTrocarEspaco,
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.ios_share),
                  title: const Text('Exportar itens'),
                  subtitle: const Text('Planilha CSV, abre no Excel'),
                  onTap: aoExportar,
                ),
              ],
            ),
          ),
          const TituloDeSecao('Aparência'),
          const _EscolhaDeTema(),
          const TituloDeSecao('Segurança'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_reset),
                  title: const Text('Trocar senha'),
                  subtitle: const Text('Receba um link por e-mail'),
                  onTap: () => _trocarSenha(context),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.logout),
                  title: const Text('Sair'),
                  onTap: () => _sair(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EscolhaDeTema extends StatelessWidget {
  const _EscolhaDeTema();

  static const _opcoes = {
    ThemeMode.system: ('Do aparelho', Icons.brightness_auto_outlined),
    ThemeMode.light: ('Claro', Icons.light_mode_outlined),
    ThemeMode.dark: ('Escuro', Icons.dark_mode_outlined),
  };

  @override
  Widget build(BuildContext context) {
    final preferencias = Services.of(context).preferencias;
    return ListenableBuilder(
      listenable: preferencias,
      builder: (context, _) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final MapEntry(key: tema, value: (rotulo, icone))
              in _opcoes.entries)
            ChoiceChip(
              avatar: Icon(
                icone,
                size: 18,
                color: tema == preferencias.tema
                    ? context.cores.sobreDestaque
                    : context.cores.textoSuave,
              ),
              label: Text(rotulo),
              selected: tema == preferencias.tema,
              onSelected: (_) => preferencias.tema = tema,
            ),
        ],
      ),
    );
  }
}
