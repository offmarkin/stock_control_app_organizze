import 'package:http/http.dart' as http;

import 'api_client.dart';

/// Operações REST comuns a quase todos os recursos da API
/// (GET lista, GET por id, POST, PUT, DELETE).
///
/// Os services são "burros": só falam HTTP e devolvem a resposta crua.
/// Conversão para modelos e tratamento de erros ficam nos repositories.
class CrudService {
  const CrudService(this.api, this.caminhoBase);

  final ApiClient api;
  final String caminhoBase;

  Future<http.Response> listar() => api.get(caminhoBase);

  Future<http.Response> buscarPorId(int id) => api.get('$caminhoBase/$id');

  Future<http.Response> criar(Map<String, dynamic> corpo) =>
      api.post(caminhoBase, corpo: corpo);

  Future<http.Response> atualizar(int id, Map<String, dynamic> corpo) =>
      api.put('$caminhoBase/$id', corpo: corpo);

  Future<http.Response> excluir(int id) => api.delete('$caminhoBase/$id');
}