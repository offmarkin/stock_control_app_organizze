import 'package:intl/intl.dart';

/// Funções de formatação usadas pelas Views (moeda, data, CPF, CNPJ).
class Formatters {
  Formatters._();

  static final NumberFormat _moeda =
  NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
  static final DateFormat _data = DateFormat('dd/MM/yyyy');

  /// 1234.5 -> "R$ 1.234,50"
  static String moeda(num valor) => _moeda.format(valor);

  /// DateTime -> "15/06/2026" (ou "-" quando nulo).
  static String data(DateTime? data) => data == null ? '-' : _data.format(data);

  /// Mantém apenas os dígitos de um texto.
  static String somenteDigitos(String texto) =>
      texto.replaceAll(RegExp(r'\D'), '');

  /// "12345678909" -> "123.456.789-09". Se não tiver 11 dígitos, devolve igual.
  static String cpf(String valor) {
    final d = somenteDigitos(valor);
    if (d.length != 11) return valor;
    return '${d.substring(0, 3)}.${d.substring(3, 6)}.${d.substring(6, 9)}-${d.substring(9)}';
  }

  /// "12345678000199" -> "12.345.678/0001-99". Se não tiver 14 dígitos, devolve igual.
  static String cnpj(String valor) {
    final d = somenteDigitos(valor);
    if (d.length != 14) return valor;
    return '${d.substring(0, 2)}.${d.substring(2, 5)}.${d.substring(5, 8)}/${d.substring(8, 12)}-${d.substring(12)}';
  }

  /// Converte o texto digitado ("12,50", "1.234,56" ou "12.5") em double.
  /// Retorna null se não for um número válido.
  static double? lerPreco(String texto) {
    var t = texto.trim();
    if (t.isEmpty) return null;
    if (t.contains(',')) {
      // Formato brasileiro: ponto = milhar, vírgula = decimal.
      t = t.replaceAll('.', '').replaceAll(',', '.');
    }
    return double.tryParse(t);
  }
}