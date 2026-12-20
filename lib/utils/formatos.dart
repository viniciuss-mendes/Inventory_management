import 'package:intl/intl.dart';

final _data = DateFormat('dd/MM/yyyy');
final _hora = DateFormat('HH:mm');
final _moeda = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');
final _decimal = NumberFormat('#,##0.0', 'pt_BR');
final _diaEMes = DateFormat('dd/MM');
final _numero = NumberFormat.decimalPattern('pt_BR');

String formatarData(DateTime data) => _data.format(data);

String formatarHora(DateTime data) => _hora.format(data);

String formatarMoeda(num valor) => _moeda.format(valor);

/// With one decimal place.
String formatarDecimal(num valor) => _decimal.format(valor);

String formatarDiaEMes(DateTime data) => _diaEMes.format(data);

String formatarNumero(num valor) => _numero.format(valor);

/// "1 dia" or "5 dias".
String formatarDias(int dias) => dias == 1 ? '1 dia' : '$dias dias';

/// "Hoje", "Ontem" or the date.
String formatarDia(DateTime data, DateTime agora) {
  final dias = DateTime.utc(agora.year, agora.month, agora.day)
      .difference(DateTime.utc(data.year, data.month, data.day))
      .inDays;
  return switch (dias) {
    0 => 'Hoje',
    1 => 'Ontem',
    _ => formatarData(data),
  };
}
