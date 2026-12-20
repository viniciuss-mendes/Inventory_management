import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/espaco.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../widgets/estados.dart';
import '../widgets/foto.dart';
import '../widgets/layout.dart';
import '../widgets/layout_autenticacao.dart' show RotuloOuProgresso;

/// Asks what to organize and creates the space. It is the first thing a new
/// account sees, and opens again for people who want another space.
class PaginaNovoEspaco extends StatefulWidget {
  const PaginaNovoEspaco({
    super.key,
    required this.usuario,
    this.topo = const [],
  });

  final AppUser usuario;

  /// Shown above the question, such as the invitations received.
  final List<Widget> topo;

  @override
  State<PaginaNovoEspaco> createState() => _PaginaNovoEspacoState();
}

class _PaginaNovoEspacoState extends State<PaginaNovoEspaco> {
  final _formKey = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: _sugestao(TipoDeEspaco.casa));
  TipoDeEspaco _tipo = TipoDeEspaco.casa;
  bool _salvando = false;

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  String _sugestao(TipoDeEspaco tipo) => switch (tipo) {
        TipoDeEspaco.casa => 'Casa de ${widget.usuario.primeiroNome}',
        TipoDeEspaco.negocio => '',
      };

  void _escolher(TipoDeEspaco tipo) {
    setState(() {
      // Keeps what was typed, but not a suggestion for the other kind.
      if (_nome.text == _sugestao(_tipo)) _nome.text = _sugestao(tipo);
      _tipo = tipo;
    });
  }

  Future<void> _criar() async {
    if (_salvando || !_formKey.currentState!.validate()) return;
    final services = Services.read(context);
    setState(() => _salvando = true);
    try {
      final id = await services.espacos.criar(
        nome: _nome.text.trim(),
        tipo: _tipo,
        dono: widget.usuario,
      );
      services.preferencias.espaco = id;
      if (mounted) Navigator.of(context).popUntil((rota) => rota.isFirst);
    } on Exception {
      if (mounted) {
        mostrarAviso(context, 'Não foi possível criar. Verifique sua conexão.');
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final voltar = Navigator.canPop(context);
    return Scaffold(
      appBar: AppBar(
        title: voltar ? const Text('Novo espaço') : const Marca(),
        actions: [
          if (!voltar)
            TextButton(
              onPressed: () => Services.read(context).auth.signOut(),
              child: const Text('Sair'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListaCentralizada(
          larguraMaxima: 640,
          topo: 8,
          children: [
            ...widget.topo,
            Text(
              'O que você quer organizar?',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Cada espaço tem seus itens e suas pessoas. Você pode ter quantos '
              'quiser e trocar entre eles.',
              style: context.textoSuave.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 20),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Expanded(
                    child: _Opcao(
                      titulo: 'Minha casa',
                      detalhe: 'Despensa, geladeira, limpeza e a lista da '
                          'família',
                      cena: const [
                        ItemFlutuante('leite', Alignment(-0.9, 0), tamanho: 88),
                        ItemFlutuante('banana', Alignment(0.9, 0.6)),
                        ItemFlutuante('maca', Alignment(0.1, 1), tamanho: 56),
                      ],
                      ativa: _tipo == TipoDeEspaco.casa,
                      aoTocar: () => _escolher(TipoDeEspaco.casa),
                    ),
                  ),
                  Expanded(
                    child: _Opcao(
                      titulo: 'Meu negócio',
                      detalhe: 'Produtos, lotes, custos e a reposição do '
                          'estoque',
                      cena: const [
                        ItemFlutuante('caixa', Alignment(0.6, 0.6)),
                        ItemFlutuante('galao', Alignment(-0.9, 0), tamanho: 84),
                      ],
                      ativa: _tipo == TipoDeEspaco.negocio,
                      aoTocar: () => _escolher(TipoDeEspaco.negocio),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('campo-nome-do-espaco'),
              controller: _nome,
              inputFormatters: [
                LengthLimitingTextInputFormatter(Espaco.limiteDoNome),
              ],
              textCapitalization: TextCapitalization.sentences,
              onFieldSubmitted: (_) => _criar(),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Dê um nome' : null,
              decoration: InputDecoration(
                labelText: 'Nome',
                hintText: _tipo == TipoDeEspaco.negocio
                    ? 'Como Mercado da Vila'
                    : null,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _salvando ? null : _criar,
              child: RotuloOuProgresso('Começar', ocupado: _salvando),
            ),
          ],
        ),
      ),
    );
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao({
    required this.titulo,
    required this.detalhe,
    required this.cena,
    required this.ativa,
    required this.aoTocar,
  });

  final String titulo;
  final String detalhe;
  final List<ItemFlutuante> cena;
  final bool ativa;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = context.cores;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: ativa,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(
            color: ativa ? cores.destaque : Colors.transparent,
            width: 2.5,
          ),
        ),
        child: InkWell(
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: CenaFlutuante(cena, escala: 0.82),
                ),
                const SizedBox(height: 12),
                Text(titulo, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(detalhe, style: context.textoSuave),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
