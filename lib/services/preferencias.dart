import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Choices that belong to this device, not to the account.
class Preferencias extends ChangeNotifier {
  /// Without [_disco], they last until the app closes.
  Preferencias([this._disco]);

  static Future<Preferencias> carregar() async =>
      Preferencias(await SharedPreferences.getInstance());

  static const _chaveDoTema = 'tema';
  static const _chaveDoEspaco = 'espaco';

  final SharedPreferences? _disco;

  late ThemeMode _tema = ThemeMode.values.firstWhere(
    (t) => t.name == _disco?.getString(_chaveDoTema),
    orElse: () => ThemeMode.system,
  );

  late String? _espaco = _disco?.getString(_chaveDoEspaco);

  ThemeMode get tema => _tema;

  set tema(ThemeMode tema) {
    _tema = tema;
    _disco?.setString(_chaveDoTema, tema.name);
    notifyListeners();
  }

  /// Id of the space that was open last.
  String? get espaco => _espaco;

  set espaco(String? id) {
    if (id == _espaco) return;
    _espaco = id;
    if (id == null) {
      _disco?.remove(_chaveDoEspaco);
    } else {
      _disco?.setString(_chaveDoEspaco, id);
    }
    notifyListeners();
  }
}
