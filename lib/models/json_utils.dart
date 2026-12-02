/// Funções auxiliares para ler JSON de forma segura (null-safety).
///
/// O Spring devolve números ora como `int` (100), ora como `double` (100.5),
/// e datas como "2026-06-15" (ou, em configurações antigas, como [2026,6,15]).
/// Estes helpers absorvem essas variações.
library;

int? asInt(dynamic valor) {
  if (valor == null) return null;
  if (valor is int) return valor;
  if (valor is num) return valor.toInt();
  return int.tryParse(valor.toString());
}

double asDouble(dynamic valor, {double padrao = 0}) {
  if (valor == null) return padrao;
  if (valor is num) return valor.toDouble();
  return double.tryParse(valor.toString()) ?? padrao;
}

String asString(dynamic valor, {String padrao = ''}) =>
    valor == null ? padrao : valor.toString();

Map<String, dynamic>? asMap(dynamic valor) =>
    valor is Map ? Map<String, dynamic>.from(valor) : null;

List<Map<String, dynamic>> asMapList(dynamic valor) {
  if (valor is! List) return const [];
  return valor
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
}

/// Lê "2026-06-15", "2026-06-15T10:00:00" ou [2026, 6, 15].
DateTime? parseData(dynamic valor) {
  if (valor == null) return null;
  if (valor is List && valor.length >= 3) {
    final ano = asInt(valor[0]);
    final mes = asInt(valor[1]);
    final dia = asInt(valor[2]);
    if (ano != null && mes != null && dia != null) {
      return DateTime(ano, mes, dia);
    }
    return null;
  }
  if (valor is String) return DateTime.tryParse(valor);
  return null;
}

/// DateTime -> "yyyy-MM-dd" (formato `LocalDate` esperado pela API).
String dataParaApi(DateTime data) {
  final a = data.year.toString().padLeft(4, '0');
  final m = data.month.toString().padLeft(2, '0');
  final d = data.day.toString().padLeft(2, '0');
  return '$a-$m-$d';
}