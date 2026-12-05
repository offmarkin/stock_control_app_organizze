/// Entrada do usuário que o ViewModel não consegue aceitar (por exemplo, texto
/// que não é número ou um campo obrigatório que ficou sem escolha).
///
/// É um erro de APRESENTAÇÃO, diferente de `ApiException` (erro da camada de
/// dados). O `BaseViewModel` captura as duas e coloca [message] em
/// `errorMessage`.
class ErroDeValidacao implements Exception {
  const ErroDeValidacao(this.message);

  /// Texto pronto para mostrar ao usuário.
  final String message;

  @override
  String toString() => 'ErroDeValidacao: $message';
}
