/// Funções puras para interpretar o que o usuário digitou.
///
/// São usadas por Models e ViewModels. Não fazem formatação para exibição:
/// isso é papel de [Formatters], usado só no lado da View.
class Texto {
  Texto._();

  /// Mantém apenas os dígitos de um texto.
  static String somenteDigitos(String texto) =>
      texto.replaceAll(RegExp(r'\D'), '');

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
