import 'package:material_ui/material_ui.dart';

import '../models/catalogo.dart';
import '../models/entrada.dart';
import '../models/item_do_catalogo.dart';
import '../models/pedido_falado.dart';
import '../models/produto.dart';
import '../models/unidade.dart';
import '../repositories/catalogo_repository.dart';
import '../services/ouvinte.dart';
import '../services/services.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/estados.dart';
import '../widgets/foto.dart';
import '../widgets/layout_autenticacao.dart' show RotuloOuProgresso;

/// Stores several items from one sentence, spoken or typed. Nothing is stored
/// before someone checks the list.
Future<void> mostrarFolhaDeFala(
  BuildContext context, {
  required Sessao sessao,
  required List<Produto> produtos,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _FolhaDeFala(sessao: sessao, produtos: produtos),
  );
}

class _FolhaDeFala extends StatefulWidget {
  const _FolhaDeFala({required this.sessao, required this.produtos});

  final Sessao sessao;
  final List<Produto> produtos;

  @override
  State<_FolhaDeFala> createState() => _FolhaDeFalaState();
}

/// An item that was understood, and what can still change before it is stored.
class _Linha {
  _Linha(this.produto, this.parecido) : somar = parecido != null;

  Produto produto;

  /// Item of the space that the units may go to.
  final Produto? parecido;
  bool somar;

  Entrada get entrada => Entrada(produto, existente: somar ? parecido : null);
}

class _FolhaDeFalaState extends State<_FolhaDeFala> {
  final _frase = TextEditingController();
  late final CatalogoRepository _catalogo;
  late final Ouvinte? _ouvinte;

  List<_Linha> _linhas = [];
  bool _ouvindo = false;
  bool _salvando = false;
  String? _aviso;

  @override
  void initState() {
    super.initState();
    final services = Services.read(context);
    _catalogo = services.catalogo;
    _ouvinte = services.ouvinte;
    if (_ouvinte != null) _ouvir();
  }

  @override
  void dispose() {
    _ouvinte?.parar();
    _frase.dispose();
    super.dispose();
  }

  Future<void> _ouvir() async {
    final antes = _frase.text.trim();
    setState(() {
      _ouvindo = true;
      _aviso = null;
    });
    var pronto = false;
    try {
      pronto = await _ouvinte!.ouvir(
        aoOuvir: (texto) {
          if (!mounted || !_ouvindo) return;
          _frase.text = [if (antes.isNotEmpty) antes, texto].join(', ');
          _interpretar();
        },
        aoParar: () {
          if (!mounted || !_ouvindo) return;
          setState(() {
            _ouvindo = false;
            if (_frase.text.isEmpty) {
              _aviso = 'Não ouvi nada. Toque no microfone ou escreva aqui.';
            }
          });
        },
      );
    } on Exception {
      // Reported below, like a missing permission.
    }
    if (!pronto && mounted) {
      setState(() {
        _ouvindo = false;
        _aviso = 'O microfone não está disponível. Escreva a lista aqui.';
      });
    }
  }

  Future<void> _interpretar() async {
    final frase = _frase.text;
    final linhas = [
      for (final falado in interpretarPedido(frase))
        _linha(falado, await _catalogo.comum(falado.nome)),
    ];
    if (mounted && frase == _frase.text) setState(() => _linhas = linhas);
  }

  _Linha _linha(ItemFalado falado, ItemDoCatalogo? comum) {
    final nome = comum?.nome ?? falado.nome;
    final unidade = falado.unidade ?? Unidade.un;
    final parecido = parecidoCom(widget.produtos, falado.nome) ??
        parecidoCom(widget.produtos, nome);
    final comparavel = parecido != null &&
        converterQuantidade(falado.quantidade, unidade, parecido.unidade) !=
            null;
    final tipo = widget.sessao.espaco.tipo;
    return _Linha(
      Produto(
        nome: nome,
        quantidade: falado.quantidade,
        unidade: unidade,
        imagem: comum?.imagem ?? '',
        setor: comum?.lugar(tipo) ??
            Catalogo.secaoDe(Catalogo.sugerir(nome)).lugar(tipo),
      ),
      comparavel ? parecido : null,
    );
  }

  void _mudar(_Linha linha, int passo) {
    final nova = linha.produto.quantidade + passo;
    if (nova < 1) return;
    setState(() => linha.produto = linha.produto.copyWith(quantidade: nova));
  }

  /// One at a time, so a failure in the middle leaves only what was not stored.
  Future<void> _guardar() async {
    if (_salvando) return;
    setState(() {
      _salvando = true;
      _aviso = null;
    });
    await _ouvinte?.parar();
    final total = _linhas.length;
    try {
      while (_linhas.isNotEmpty) {
        await widget.sessao.guardar(_linhas.first.entrada);
        if (!mounted) return;
        setState(() => _linhas.removeAt(0));
      }
      if (!mounted) return;
      mostrarAviso(
        context,
        total == 1 ? '1 item guardado' : '$total itens guardados',
      );
      Navigator.pop(context);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        _aviso = 'Estes não foram guardados. Verifique sua conexão.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ouvinte = _ouvinte;
    return SingleChildScrollView(
      // Keeps the form above the keyboard.
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _ouvindo ? 'Pode falar…' : 'O que chegou?',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            'Por exemplo: duas caixas de leite, um quilo de arroz e meia dúzia '
            'de ovos.',
            style: context.textoSuave,
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('campo-fala'),
            controller: _frase,
            minLines: 2,
            maxLines: 4,
            readOnly: _salvando,
            onChanged: (_) {
              // Typing takes over from the microphone.
              if (_ouvindo) {
                setState(() => _ouvindo = false);
                ouvinte?.parar();
              }
              _interpretar();
            },
            decoration: InputDecoration(
              hintText: ouvinte == null ? 'Escreva a lista' : 'Fale ou escreva',
              suffixIcon: ouvinte == null
                  ? null
                  : IconButton(
                      tooltip: _ouvindo ? 'Parar de ouvir' : 'Ouvir',
                      color: _ouvindo ? context.cores.critico : null,
                      icon: Icon(_ouvindo ? Icons.stop_circle : Icons.mic),
                      onPressed: _salvando
                          ? null
                          : (_ouvindo ? ouvinte.parar : _ouvir),
                    ),
            ),
          ),
          if (_aviso case final aviso?) ...[
            const SizedBox(height: 8),
            Text(aviso, style: TextStyle(color: context.cores.critico)),
          ],
          const SizedBox(height: 8),
          for (final linha in _linhas)
            _LinhaFalada(
              linha,
              aoMudar: (passo) => _mudar(linha, passo),
              aoSomar: (somar) => setState(() => linha.somar = somar),
              aoTirar: () => setState(() => _linhas.remove(linha)),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _linhas.isEmpty || _salvando ? null : _guardar,
            child: RotuloOuProgresso(
              switch (_linhas.length) {
                0 => 'Guardar',
                1 => 'Guardar 1 item',
                final n => 'Guardar $n itens',
              },
              ocupado: _salvando,
            ),
          ),
          if (ouvinte != null) ...[
            const SizedBox(height: 12),
            Text(
              'Quem transforma a fala em texto é o serviço de voz do seu '
              'aparelho ou navegador. O app não grava o áudio.',
              textAlign: TextAlign.center,
              style: context.textoSuave.copyWith(fontSize: 12.5),
            ),
          ],
        ],
      ),
    );
  }
}

class _LinhaFalada extends StatelessWidget {
  const _LinhaFalada(
    this.linha, {
    required this.aoMudar,
    required this.aoSomar,
    required this.aoTirar,
  });

  final _Linha linha;
  final ValueChanged<int> aoMudar;
  final ValueChanged<bool> aoSomar;
  final VoidCallback aoTirar;

  @override
  Widget build(BuildContext context) {
    final produto = linha.produto;
    final parecido = linha.parecido;
    final passo = passoDe(produto.unidade);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Foto(
                parecido?.imagem ?? produto.imagem,
                nome: parecido?.nome ?? produto.nome,
                tamanho: 48,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      produto.nome,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      [
                        '${formatarNumero(produto.quantidade)} '
                            '${produto.unidade.sigla}',
                        if (!linha.somar) 'novo em ${produto.setor}',
                      ].join(' · '),
                      style: context.textoSuave,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Menos ${produto.nome}',
                onPressed: () => aoMudar(-passo),
                icon: const Icon(Icons.remove),
              ),
              IconButton(
                tooltip: 'Mais ${produto.nome}',
                onPressed: () => aoMudar(passo),
                icon: const Icon(Icons.add),
              ),
              IconButton(
                tooltip: 'Tirar ${produto.nome}',
                onPressed: aoTirar,
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
          if (parecido != null)
            FilterChip(
              label: Text('Somar a ${parecido.nome}'),
              selected: linha.somar,
              onSelected: aoSomar,
            ),
        ],
      ),
    );
  }
}
