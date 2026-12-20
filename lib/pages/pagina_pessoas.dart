import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/espaco.dart';
import '../services/services.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../utils/convites.dart';
import '../utils/formatos.dart';
import '../widgets/avatar.dart';
import '../widgets/estados.dart';
import '../widgets/itens.dart';
import '../widgets/layout.dart';
import '../widgets/layout_autenticacao.dart';

/// The people who share a space: who they are, what they can do and the
/// invitations still open.
class PaginaPessoas extends StatefulWidget {
  const PaginaPessoas({super.key, required this.sessao});

  final Sessao sessao;

  @override
  State<PaginaPessoas> createState() => _PaginaPessoasState();
}

class _PaginaPessoasState extends State<PaginaPessoas> {
  late final Stream<List<Espaco>> _espacos;
  Stream<List<Convite>>? _convites;

  @override
  void initState() {
    super.initState();
    final repositorio = Services.read(context).espacos;
    // Follows the space, so changes made by someone else show up here.
    _espacos = repositorio.watchDe(widget.sessao.usuario.id);
    if (widget.sessao.papel.podeGerir) {
      _convites = repositorio.watchConvites(widget.sessao.espaco.id);
    }
  }

  Future<void> _tentar(Future<void> Function() acao, String sucesso) async {
    try {
      await acao();
      if (mounted) mostrarAviso(context, sucesso);
    } on Exception {
      if (mounted) {
        mostrarAviso(context, 'Não foi possível. Verifique sua conexão.');
      }
    }
  }

  Future<void> _convidar(Sessao sessao) async {
    final convite = await showModalBottomSheet<Convite>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FolhaDeConvite(sessao: sessao),
    );
    if (convite != null && mounted) await _enviar(convite);
  }

  Future<void> _enviar(Convite convite) async {
    final (:assunto, :texto) = mensagemDeConvite(convite);
    try {
      await Services.read(context).enviar(
        para: convite.email,
        assunto: assunto,
        texto: texto,
      );
    } on Exception {
      if (mounted) mostrarAviso(context, 'Não foi possível abrir o envio.');
    }
  }

  Future<void> _copiar(Convite convite) async {
    await Clipboard.setData(
      ClipboardData(text: mensagemDeConvite(convite).texto),
    );
    if (mounted) mostrarAviso(context, 'Convite copiado');
  }

  Future<void> _renomear(Sessao sessao) async {
    final nome = await showDialog<String>(
      context: context,
      builder: (_) => _DialogoDeNome(sessao.espaco.nome),
    );
    if (nome == null || nome == sessao.espaco.nome || !mounted) return;
    final espacos = Services.read(context).espacos;
    await _tentar(
      () => espacos.renomear(sessao.espaco, nome),
      'Nome atualizado',
    );
  }

  Future<void> _remover(Sessao sessao, Membro membro) async {
    final sair = membro.id == sessao.usuario.id;
    final nome = sessao.espaco.nome;
    final ok = await confirmar(
      context,
      titulo: sair ? 'Sair de $nome?' : 'Remover ${membro.nome}?',
      mensagem: sair
          ? 'Você deixa de ver os itens. Para voltar, alguém precisa convidar '
              'você de novo.'
          : 'Essa pessoa deixa de ver $nome. O que ela registrou continua no '
              'histórico.',
      acao: sair ? 'Sair' : 'Remover',
    );
    if (!ok || !mounted) return;
    final espacos = Services.read(context).espacos;
    final navegador = Navigator.of(context);
    await _tentar(
      () => espacos.remover(sessao.espaco, membro.id),
      sair ? 'Você saiu de $nome' : '${membro.nome} não participa mais',
    );
    if (sair && mounted) navegador.popUntil((rota) => rota.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Espaco>>(
      stream: _espacos,
      builder: (context, snapshot) {
        final espaco = snapshot.data
                ?.where((e) => e.id == widget.sessao.espaco.id)
                .firstOrNull ??
            widget.sessao.espaco;
        final sessao = widget.sessao.com(espaco);
        final gere = sessao.papel.podeGerir;
        return Scaffold(
          appBar: AppBar(
            title: Text(sessao.vocabulario.pessoas),
            actions: [
              if (gere)
                IconButton(
                  tooltip: 'Mudar o nome do espaço',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _renomear(sessao),
                ),
            ],
          ),
          floatingActionButton: !gere
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _convidar(sessao),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Convidar'),
                ),
          body: ListaCentralizada(
            children: [
              Text(
                'Quem está em ${espaco.nome} vê os mesmos itens, a mesma lista '
                'de compras e o mesmo histórico.',
                style: context.textoSuave.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    for (final m in espaco.membros) _pessoa(sessao, m),
                  ],
                ),
              ),
              if (_convites case final convites? when gere)
                StreamBuilder<List<Convite>>(
                  stream: convites,
                  builder: (context, snapshot) =>
                      _abertos(snapshot.data ?? const []),
                ),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }

  Widget _pessoa(Sessao sessao, Membro m) {
    final voce = m.id == sessao.usuario.id;
    final dono = m.papel == Papel.dono;
    final podeMudar = sessao.papel.podeGerir && !dono && !voce;
    final espacos = Services.read(context).espacos;
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      leading: Avatar(m.nome),
      title: Text(voce ? '${m.nome} (você)' : m.nome),
      subtitle: Text('${m.papel.label}\n${m.email}'),
      isThreeLine: true,
      trailing: !podeMudar && (!voce || dono)
          ? null
          : PopupMenuButton<VoidCallback>(
              tooltip: 'Opções de ${m.nome}',
              onSelected: (acao) => acao(),
              itemBuilder: (_) => [
                if (podeMudar)
                  for (final p in [Papel.administrador, Papel.participante])
                    if (p != m.papel)
                      PopupMenuItem(
                        value: () => _tentar(
                          () => espacos.mudarPapel(sessao.espaco, m.id, p),
                          '${m.nome} agora é ${p.label.toLowerCase()}',
                        ),
                        child: Text('Tornar ${p.label.toLowerCase()}'),
                      ),
                PopupMenuItem(
                  value: () => _remover(sessao, m),
                  child: Text(voce ? 'Sair deste espaço' : 'Remover'),
                ),
              ],
            ),
    );
  }

  Widget _abertos(List<Convite> convites) {
    if (convites.isEmpty) return const SizedBox.shrink();
    final espacos = Services.read(context).espacos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TituloDeSecao('Convites abertos'),
        Card(
          child: Column(
            children: [
              for (final c in convites)
                ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                  leading: const Icon(Icons.mail_outline),
                  title: Text(c.email),
                  subtitle: Text(
                    '${c.papel.label}, vale até ${formatarData(c.expiraEm)}',
                  ),
                  onTap: () => _enviar(c),
                  trailing: PopupMenuButton<VoidCallback>(
                    tooltip: 'Opções do convite para ${c.email}',
                    onSelected: (acao) => acao(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: () => _enviar(c),
                        child: const Text('Enviar de novo'),
                      ),
                      PopupMenuItem(
                        value: () => _copiar(c),
                        child: const Text('Copiar convite'),
                      ),
                      PopupMenuItem(
                        value: () => _tentar(
                          () => espacos.descartar(c),
                          'Convite cancelado',
                        ),
                        child: const Text('Cancelar convite'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Asks for an email and a role, and pops with the invitation.
class _FolhaDeConvite extends StatefulWidget {
  const _FolhaDeConvite({required this.sessao});

  final Sessao sessao;

  @override
  State<_FolhaDeConvite> createState() => _FolhaDeConviteState();
}

class _FolhaDeConviteState extends State<_FolhaDeConvite> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  Papel _papel = Papel.participante;
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _convidar() async {
    if (_salvando || !_formKey.currentState!.validate()) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      final convite = await Services.read(context).espacos.convidar(
            espaco: widget.sessao.espaco,
            email: _email.text,
            papel: _papel,
            autor: widget.sessao.usuario,
          );
      if (mounted) Navigator.pop(context, convite);
    } on ConviteException catch (e) {
      if (mounted) setState(() => _erro = e.falha.mensagem);
    } on Exception {
      if (mounted) {
        setState(() => _erro = 'Não foi possível. Verifique sua conexão.');
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Convidar para ${widget.sessao.espaco.nome}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Só entra quem confirmar este e-mail. O convite vale por '
              '${Convite.validade.inDays} dias.',
              style: context.textoSuave.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 18),
            TextFormField(
              key: const Key('campo-email-do-convite'),
              controller: _email,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              validator: validarEmail,
              onFieldSubmitted: (_) => _convidar(),
              decoration: InputDecoration(
                labelText: 'E-mail da pessoa',
                prefixIcon: const Icon(Icons.mail_outline),
                errorText: _erro,
              ),
            ),
            const SizedBox(height: 8),
            RadioGroup<Papel>(
              groupValue: _papel,
              onChanged: (p) => setState(() => _papel = p!),
              child: Column(
                children: [
                  for (final p in [Papel.participante, Papel.administrador])
                    RadioListTile<Papel>(
                      contentPadding: EdgeInsets.zero,
                      value: p,
                      title: Text(p.label),
                      subtitle: Text(p.descricao),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _salvando ? null : _convidar,
              child: RotuloOuProgresso('Enviar convite', ocupado: _salvando),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogoDeNome extends StatefulWidget {
  const _DialogoDeNome(this.atual);

  final String atual;

  @override
  State<_DialogoDeNome> createState() => _DialogoDeNomeState();
}

class _DialogoDeNomeState extends State<_DialogoDeNome> {
  late final _nome = TextEditingController(text: widget.atual);

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  void _salvar() {
    final nome = _nome.text.trim();
    if (nome.isNotEmpty) Navigator.pop(context, nome);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nome do espaço'),
      content: TextField(
        controller: _nome,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [
          LengthLimitingTextInputFormatter(Espaco.limiteDoNome),
        ],
        onSubmitted: (_) => _salvar(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _salvar, child: const Text('Salvar')),
      ],
    );
  }
}
