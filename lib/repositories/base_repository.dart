import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/json_utils.dart';
import 'api_exception.dart';

/// Base dos repositories: envia a requisição, trata erros e converte o JSON.
///
/// Os services só falam HTTP e devolvem o [http.Response] cru. Aqui fica o que
/// é comum a todos os repositories:
///  - [enviar]: executa a chamada, traduz falhas de rede/timeout e respostas
///    fora de 2xx em [ApiException];
///  - [objeto] / [lista]: leem o corpo (sempre como UTF-8) como JSON.
abstract class BaseRepository {
  const BaseRepository();

  /// Executa [requisicao] e devolve a resposta SOMENTE se o status for 2xx.
  /// Caso contrário lança [ApiException] com uma mensagem amigável.
  Future<http.Response> enviar(
    Future<http.Response> Function() requisicao,
  ) async {
    final http.Response resposta;
    try {
      resposta = await requisicao();
    } on TimeoutException {
      throw const ApiException(
        'O servidor demorou demais para responder. Tente novamente.',
      );
    } catch (_) {
      // SocketException, ClientException etc.: não houve resposta do servidor.
      throw const ApiException(
        'Não foi possível conectar ao servidor. Verifique sua conexão.',
      );
    }

    if (resposta.statusCode < 200 || resposta.statusCode >= 300) {
      throw ApiException(
        _mensagemDeErro(resposta),
        statusCode: resposta.statusCode,
      );
    }
    return resposta;
  }

  /// Garante que o registro já foi salvo (tem id) antes de editar/excluir.
  int exigirId(int? id, String entidade) {
    if (id == null) {
      throw ApiException('$entidade ainda não foi salvo(a) (sem ID).');
    }
    return id;
  }

  /// Corpo da resposta como `Map` (objeto JSON).
  Map<String, dynamic> objeto(http.Response resposta) {
    final dados = asMap(_decodificar(resposta));
    if (dados == null) {
      throw ApiException(
        'Resposta inesperada do servidor.',
        statusCode: resposta.statusCode,
      );
    }
    return dados;
  }

  /// Corpo da resposta como lista de objetos JSON (vazia se não for lista).
  List<Map<String, dynamic>> lista(http.Response resposta) =>
      asMapList(_decodificar(resposta));

  // ------------------------------------------------------------------ privado

  dynamic _decodificar(http.Response resposta) {
    if (resposta.bodyBytes.isEmpty) return null;
    try {
      // Decodifica os bytes como UTF-8 (o `body` do http usa latin1 quando a
      // API não informa o charset, o que quebraria os acentos).
      return jsonDecode(utf8.decode(resposta.bodyBytes, allowMalformed: true));
    } on FormatException {
      throw ApiException(
        'Resposta inválida do servidor.',
        statusCode: resposta.statusCode,
      );
    }
  }

  /// Extrai a mensagem do `ExceptionResponse` da API.
  ///
  /// Em erros de validação o `details` traz uma linha "campo: mensagem" por
  /// erro; nesse caso mostramos só as mensagens. Nos demais usamos `message`.
  String _mensagemDeErro(http.Response resposta) {
    try {
      final dados = asMap(
        jsonDecode(utf8.decode(resposta.bodyBytes, allowMalformed: true)),
      );
      if (dados != null) {
        final mensagem = asString(dados['message']).trim();

        // Só interpretamos `details` como "campo: mensagem" quando o erro é de
        // validação; nos outros casos ele traz texto técnico (ex.: "uri=...").
        if (mensagem.toLowerCase().contains('valida')) {
          final mensagensDeCampo = asString(dados['details'])
              .split('\n')
              .map((linha) => linha.trim())
              .where((linha) => linha.contains(': '))
              .map((linha) => linha.substring(linha.indexOf(': ') + 2).trim())
              .where((texto) => texto.isNotEmpty)
              .toList();
          if (mensagensDeCampo.isNotEmpty) return mensagensDeCampo.join('\n');
        }
        if (mensagem.isNotEmpty) return mensagem;
      }
    } on FormatException {
      // corpo vazio ou que não é JSON: usa a mensagem padrão do status abaixo
    }
    return _mensagemPadrao(resposta.statusCode);
  }

  String _mensagemPadrao(int status) {
    if (status == 400) return 'Requisição inválida. Confira os dados enviados.';
    if (status == 404) return 'Registro não encontrado.';
    if (status == 409) {
      return 'Este registro está vinculado a outro e não pode ser alterado ou removido.';
    }
    if (status >= 500) return 'Erro interno no servidor. Tente novamente.';
    return 'Erro inesperado (HTTP $status).';
  }
}
