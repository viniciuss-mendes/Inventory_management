import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app.dart';
import '../models/app_user.dart';
import '../repositories/auth_repository.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import 'auth_demo.dart';
import 'dados_demo.dart';
import 'leitor_demo.dart';
import 'repositorios_em_memoria.dart';

/// The real app on top of fictional data in memory. A bar at the top switches
/// between people with different access and starts over.
class DemoApp extends StatefulWidget {
  const DemoApp({super.key, this.compartilhar = _baixar});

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
  late InMemoryProductRepository _estoque;
  late GlobalKey<NavigatorState> _navegador;

  @override
  void initState() {
    super.initState();
    _preparar();
  }

  void _preparar() {
    final dados = gerarDadosDemo(DateTime.now());
    _auth = DemoAuthRepository();
    _usuarios = InMemoryUserRepository(equipeDemo);
    _estoque = InMemoryProductRepository(dados.produtos, dados.historico);
    _navegador = GlobalKey();
  }

  void _entrarComo(AppUser usuario) {
    // Screens opened by the previous person must not stay on top.
    _navegador.currentState?.popUntil((rota) => rota.isFirst);
    _auth.entrarComo(usuario);
  }

  @override
  Widget build(BuildContext context) {
    return Services(
      // A new set of data starts every screen over.
      key: ObjectKey(_estoque),
      auth: _auth,
      users: _usuarios,
      products: _estoque,
      compartilhar: widget.compartilhar,
      escanear: escolherCodigoDemo,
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
    marina: 'Administradora',
    rafael: 'Funcionário',
    julia: 'Sem aprovação',
  };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.superficieAlta,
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
                    const Icon(
                      Icons.science_outlined,
                      size: 18,
                      color: AppColors.destaque,
                    ),
                    Text(
                      MediaQuery.sizeOf(context).width < 600
                          ? 'Demo:'
                          : 'Demonstração. Ver como:',
                    ),
                    for (final MapEntry(key: usuario, value: rotulo)
                        in _perfis.entries)
                      ChoiceChip(
                        label: Text(rotulo),
                        selected: snapshot.data?.id == usuario.id,
                        onSelected: (_) => widget.aoEntrar(usuario),
                      ),
                    TextButton.icon(
                      onPressed: widget.aoRecomecar,
                      icon: const Icon(Icons.restart_alt, size: 18),
                      label: const Text('Recomeçar'),
                    ),
                    const Text(
                      'Dados fictícios: nada sai do seu navegador.',
                      style: TextStyle(color: AppColors.textoSuave),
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
