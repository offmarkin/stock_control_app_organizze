import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';

/// Cliente HTTP fino compartilhado pelos services.
///
/// Responsabilidades: montar a URL (baseUrl + caminho), enviar os cabeçalhos
/// JSON, aplicar timeout e serializar o corpo. Ele NÃO interpreta a resposta:
/// devolve o [http.Response] cru para o repository decidir o que fazer.
class ApiClient {
  ApiClient({http.Client? client, this.tokenProvider})
      : _client = client ?? http.Client();

  final http.Client _client;

  /// Fornece o token de acesso a cada requisição (ou null/vazio se não houver).
  ///
  /// A API atual NÃO tem autenticação (não há Spring Security nem endpoint de
  /// login), então por padrão nenhum token é enviado. Se ela ganhar JWT, basta
  /// passar aqui o token da sessão e o cabeçalho `Authorization: Bearer <token>`
  /// passa a ser enviado em todas as chamadas, sem mexer nos services.
  final String? Function()? tokenProvider;

  /// Cabeçalhos de toda requisição (calculados a cada chamada por causa do token).
  Map<String, String> get _cabecalhos {
    final token = tokenProvider?.call();
    return {
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Uri _uri(String caminho, [Map<String, String>? query]) {
    final uri = Uri.parse('${ApiConstants.baseUrl}$caminho');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<http.Response> get(String caminho, {Map<String, String>? query}) {
    return _client
        .get(_uri(caminho, query), headers: _cabecalhos)
        .timeout(ApiConstants.timeout);
  }

  Future<http.Response> post(String caminho, {Object? corpo}) {
    return _client
        .post(
      _uri(caminho),
      headers: _cabecalhos,
      body: corpo == null ? null : jsonEncode(corpo),
    )
        .timeout(ApiConstants.timeout);
  }

  Future<http.Response> put(String caminho, {Object? corpo}) {
    return _client
        .put(
      _uri(caminho),
      headers: _cabecalhos,
      body: corpo == null ? null : jsonEncode(corpo),
    )
        .timeout(ApiConstants.timeout);
  }

  Future<http.Response> patch(String caminho, {Map<String, String>? query}) {
    return _client
        .patch(_uri(caminho, query), headers: _cabecalhos)
        .timeout(ApiConstants.timeout);
  }

  Future<http.Response> delete(String caminho) {
    return _client
        .delete(_uri(caminho), headers: _cabecalhos)
        .timeout(ApiConstants.timeout);
  }

  void close() => _client.close();
}