import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app.dart';
import '../models/app_user.dart';
import '../repositories/auth_repository.dart';
import '../repositories/catalogo_repository.dart';
import '../services/ouvinte.dart';
import '../services/preferencias.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import 'auth_demo.dart';
import 'dados_demo.dart';
import 'leitor_demo.dart';
import 'repositorios_em_memoria.dart';

/// The real app on top of fictional data in memory. A bar at the top switches
/// between people with different access and starts over.
class DemoApp extends StatefulWidget {
  const DemoApp({
    super.key,
    required this.catalogo,
    this.ouvinte,
    this.compartilhar = _baixar,
  });

  final CatalogoRepository catalogo;
  final Ouvinte? ouvinte;
  final CompartilharArquivo compartilhar;

  /// In the browser, saving a file downloads it.
  static Future<void> _baixar(String nome, String conteudo) {
    return XFile.fromData(
      utf8.encode(conteudo),
      mimeType: 'text/csv',
      name: nome,
    ).saveTo(nome);
  }

  @override
  State<DemoApp> createState() => _DemoAppState();
}

class _DemoAppState extends State<DemoApp> {
  late DemoAuthRepository _auth;
  late InMemoryUserRepository _usuarios;
  late InMemoryEspacoRepository _espacos;
  late Map<String, InMemoryProductRepository> _estoques;
  late Map<String, InMemoryListaRepository> _listas;
  late Preferencias _preferencias;
  late GlobalKey<NavigatorState> _navegador;

  @override
  void initState() {
    super.initState();
    _preparar();
  }

  void _preparar() {
    final agora = DateTime.now();
    final mercado = gerarMercadoDemo(agora);
    final casa = gerarCasaDemo(agora);
    _auth = DemoAuthRepository();
    _usuarios = InMemoryUserRepository(pessoasDemo);
    _espacos = InMemoryEspacoRepository(
      [mercadoDemo, casaDemo],
      [conviteDemo(agora)],
    );
    _estoques = {
      mercadoDemo.id:
          InMemoryProductRepository(mercado.produtos, mercado.historico),
      casaDemo.id: InMemoryProductRepository(
        casa.produtos,
        casa.historico,
        casaDemo.tipo.diasDeAviso,
      ),
    };
    _listas = {casaDemo.id: InMemoryListaRepository(listaDaCasaDemo)};
    _preferencias = Preferencias()..espaco = casaDemo.id;
    _navegador = GlobalKey();
  }

  void _entrarComo(AppUser usuario) {
    // Screens opened by the previous person must not stay on top.
    _navegador.currentState?.popUntil((rota) => rota.isFirst);
    _auth.entrarComo(usuario);
  }

  /// Shows the invitation instead of opening an email app.
  Future<void> _mostrarConvite({
    required String para,
    required String assunto,
    required String texto,
  }) {
    return showDialog<void>(
      context: _navegador.currentContext!,
      builder: (context) => AlertDialog(
        title: Text(assunto),
        scrollable: true,
        content: Text(
          'No app, seu e-mail abre com esta mensagem pronta para $para:'
          '\n\n$texto',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendi'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Services(
      // A new set of data starts every screen over.
      key: ObjectKey(_estoques),
      auth: _auth,
      users: _usuarios,
      espacos: _espacos,
      estoqueDe: (e) => _estoques.putIfAbsent(
        e.id,
        () => InMemoryProductRepository([], [], e.tipo.diasDeAviso),
      ),
      listaDe: (e) => _listas.putIfAbsent(e.id, InMemoryListaRepository.new),
      preferencias: _preferencias,
      enviar: _mostrarConvite,
      compartilhar: widget.compartilhar,
      catalogo: widget.catalogo,
      ouvinte: widget.ouvinte,
      escanear: escolherCodigoDemo,
      lerFoto: escolherFotoDemo,
      child: InventoryApp(
        navigatorKey: _navegador,
        builder: (context, child) => Column(
          children: [
            _BarraDaDemo(
              conta: _auth.watchUser(),
              aoEntrar: _entrarComo,
              aoRecomecar: () => setState(_preparar),
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: child!,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sits outside the navigator, so it has no menus or tooltips.
class _BarraDaDemo extends StatefulWidget {
  const _BarraDaDemo({
    required this.conta,
    required this.aoEntrar,
    required this.aoRecomecar,
  });

  final Stream<AuthUser?> conta;
  final ValueChanged<AppUser> aoEntrar;
  final VoidCallback aoRecomecar;

  @override
  State<_BarraDaDemo> createState() => _BarraDaDemoState();
}

class _BarraDaDemoState extends State<_BarraDaDemo> {
  // Kept, because the parent builds a new stream every time.
  late final _conta = widget.conta;

  static const _perfis = {
    marina: 'Marina, dona',
    rafael: 'Rafael, da equipe',
    julia: 'Júlia, convidada',
  };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Cores.vitrine,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: StreamBuilder<AuthUser?>(
            stream: _conta,
            builder: (context, snapshot) => SizedBox(
              width: double.infinity,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  spacing: 8,
                  children: [
                    Text(
                      MediaQuery.sizeOf(context).width < 600
                          ? 'Demo:'
                          : 'Demonstração. Ver como:',
                      style: const TextStyle(color: Cores.sobreVitrine),
                    ),
                    for (final MapEntry(key: usuario, value: rotulo)
                        in _perfis.entries)
                      ChoiceChip(
                        label: Text(rotulo),
                        labelStyle: TextStyle(
                          color: snapshot.data?.id == usuario.id
                              ? Cores.sobreEtiqueta
                              : Cores.sobreVitrine,
                        ),
                        backgroundColor: Cores.vitrineClara,
                        selectedColor: Cores.etiqueta,
                        side: BorderSide.none,
                        selected: snapshot.data?.id == usuario.id,
                        onSelected: (_) => widget.aoEntrar(usuario),
                      ),
                    TextButton.icon(
                      onPressed: widget.aoRecomecar,
                      icon: const Icon(Icons.restart_alt, size: 18),
                      label: const Text('Recomeçar'),
                      style: TextButton.styleFrom(
                        foregroundColor: Cores.etiqueta,
                      ),
                    ),
                    const Text(
                      'Dados fictícios, guardados só nesta aba.',
                      style: TextStyle(color: Cores.sobreVitrineSuave),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
