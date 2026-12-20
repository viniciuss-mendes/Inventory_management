import 'package:speech_to_text/speech_to_text.dart';

/// Writes down what is said in Portuguese.
abstract class Ouvinte {
  /// Starts to listen. [aoOuvir] gets everything said so far each time it
  /// changes, and [aoParar] is called when the listening ends for any reason.
  ///
  /// Completes with false when there is no microphone, speech service or
  /// permission.
  Future<bool> ouvir({
    required void Function(String texto) aoOuvir,
    required void Function() aoParar,
  });

  Future<void> parar();
}

/// The speech service of the phone or browser.
class OuvinteDoAparelho implements Ouvinte {
  final _servico = SpeechToText();
  void Function()? _aoParar;

  @override
  Future<bool> ouvir({
    required void Function(String texto) aoOuvir,
    required void Function() aoParar,
  }) async {
    _aoParar = aoParar;
    final pronto = await _servico.initialize(
      onError: (_) => _terminar(),
      onStatus: (situacao) {
        if (situacao == SpeechToText.doneStatus) _terminar();
      },
      // Asking for Bluetooth too would scare people for little gain.
      options: [SpeechToText.androidNoBluetooth],
    );
    if (!pronto) return false;
    await _servico.listen(
      onResult: (resultado) => aoOuvir(resultado.recognizedWords),
      listenOptions: SpeechListenOptions(
        localeId: 'pt_BR',
        listenMode: ListenMode.dictation,
        cancelOnError: true,
        // Long enough to look for the next thing in the bag.
        pauseFor: const Duration(seconds: 5),
        listenFor: const Duration(minutes: 1),
      ),
    );
    return true;
  }

  void _terminar() {
    _aoParar?.call();
    _aoParar = null;
  }

  @override
  Future<void> parar() => _servico.stop();
}
