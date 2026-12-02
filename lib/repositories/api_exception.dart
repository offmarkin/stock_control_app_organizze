/// Erro "amigável" da camada de dados.
///
/// Os repositories convertem falhas de rede e respostas de erro da API
/// (`ExceptionResponse`: timestamp, message, details) nesta exceção. O
/// `BaseViewModel` captura-a e coloca [message] em `errorMessage`, que as
/// Views exibem em um SnackBar.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  /// Texto pronto para mostrar ao usuário.
  final String message;

  /// Código HTTP da resposta (null quando o erro não veio do servidor,
  /// por exemplo falha de conexão ou timeout).
  final int? statusCode;

  @override
  String toString() => 'ApiException(${statusCode ?? '-'}): $message';
}
