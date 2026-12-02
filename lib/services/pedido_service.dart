import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import 'api_client.dart';
import 'crud_service.dart';

/// Endpoints de `/pedidos`.
class PedidoService extends CrudService {
  PedidoService(ApiClient api) : super(api, ApiConstants.pedidos);

  /// PATCH /pedidos/{id}/cancelar (só pedidos ABERTO podem ser cancelados).
  Future<http.Response> cancelar(int id) =>
      api.patch('$caminhoBase/$id/cancelar');
}