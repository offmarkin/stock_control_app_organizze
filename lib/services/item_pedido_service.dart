import '../constants/api_constants.dart';
import 'api_client.dart';
import 'crud_service.dart';

/// Endpoints de `/itens-pedido`.
///
/// POST baixa o estoque automaticamente (e responde 400 com a mensagem
/// "Estoque insuficiente para o produto: ..." quando não há saldo).
/// DELETE devolve a quantidade ao estoque e recalcula o total do pedido.
class ItemPedidoService extends CrudService {
  ItemPedidoService(ApiClient api) : super(api, ApiConstants.itensPedido);
}