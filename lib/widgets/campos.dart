import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/formatos.dart';

/// A number that can be typed, or changed with a button on each side.
class CampoDeQuantidade extends StatelessWidget {
  const CampoDeQuantidade({
    super.key,
    required this.controller,
    required this.aoMudar,
    this.campo,
    this.rotulo = 'Quantidade',
    this.erro,
    this.passo = 1,
  });

  final TextEditingController controller;
  final VoidCallback aoMudar;

  /// Key of the text field.
  final Key? campo;
  final String rotulo;
  final String? erro;
  final int passo;

  void _somar(int passo) {
    final novo = (int.tryParse(controller.text) ?? 0) + passo;
    if (novo < 0) return;
    controller.text = '$novo';
    aoMudar();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        IconButton.filledTonal(
          tooltip: 'Diminuir',
          onPressed: () => _somar(-passo),
          icon: const Icon(Icons.remove),
        ),
        Expanded(
          child: TextField(
            key: campo,
            controller: controller,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
            onChanged: (_) => aoMudar(),
            style: const TextStyle(
              fontFamily: fonteDeTitulo,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
            decoration: InputDecoration(labelText: rotulo, errorText: erro),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Aumentar',
          onPressed: () => _somar(passo),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

/// Opens a calendar when tapped. The date can be cleared.
class CampoDeData extends StatelessWidget {
  const CampoDeData({
    super.key,
    required this.rotulo,
    required this.data,
    required this.aoMudar,
    this.validar,
  });

  final String rotulo;
  final DateTime? data;
  final ValueChanged<DateTime?> aoMudar;
  final String? Function()? validar;

  Future<void> _escolher(BuildContext context) async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: data ?? hoje,
      firstDate: DateTime(2000),
      lastDate: DateTime(hoje.year + 20),
    );
    if (escolhida != null) aoMudar(escolhida);
  }

  @override
  Widget build(BuildContext context) {
    return FormField<DateTime>(
      validator: (_) => validar?.call(),
      builder: (campo) => Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _escolher(context),
          child: InputDecorator(
            isEmpty: data == null,
            decoration: InputDecoration(
              labelText: rotulo,
              errorText: campo.errorText,
              suffixIcon: data == null
                  ? const Icon(Icons.calendar_today_outlined)
                  : IconButton(
                      tooltip: 'Limpar data',
                      icon: const Icon(Icons.close),
                      onPressed: () => aoMudar(null),
                    ),
            ),
            child: data == null
                ? null
                : Text(
                    formatarData(data!),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
          ),
        ),
      ),
    );
  }
}
