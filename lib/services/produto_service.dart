import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import 'api_client.dart';
import 'crud_service.dart';

/// Endpoints de `/produtos`.
class ProdutoService extends CrudService {
  ProdutoService(ApiClient api) : super(api, ApiConstants.produtos);

  /// PATCH /produtos/{id}/preco?novoPreco=...
  Future<http.Response> atualizarPreco(int id, double novoPreco) => api.patch(
    '$caminhoBase/$id/preco',
    query: {'novoPreco': novoPreco.toString()},
  );
}