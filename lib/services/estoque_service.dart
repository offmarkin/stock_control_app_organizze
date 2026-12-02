import '../constants/api_constants.dart';
import 'api_client.dart';
import 'crud_service.dart';

/// Endpoints de `/estoques`.
///
/// - POST `/estoques` registra uma nova entrada (lote) e SOMA a quantidade ao
///   saldo global do produto.
/// - PUT `/estoques/{id}` ajusta um lote e corrige o saldo pela diferença.
class EstoqueService extends CrudService {
  EstoqueService(ApiClient api) : super(api, ApiConstants.estoques);
}