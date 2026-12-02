import '../models/item_pedido.dart';
import '../services/item_pedido_service.dart';
import 'base_repository.dart';

/// Acesso aos itens de pedido (`/itens-pedido`).
///
/// A API baixa o estoque ao adicionar um item e o devolve ao removê-lo.
class ItemPedidoRepository extends BaseRepository {
  ItemPedidoRepository(this._service);

  final ItemPedidoService _service;

  /// POST /itens-pedido. Responde 400 "Estoque insuficiente..." sem saldo.
  Future<ItemPedido> adicionar(ItemPedido item) async {
    final resposta = await enviar(() => _service.criar(item.toJson()));
    return ItemPedido.fromJson(objeto(resposta));
  }

  /// DELETE /itens-pedido/{id}: devolve a quantidade ao estoque.
  Future<void> remover(int id) async {
    await enviar(() => _service.excluir(id));
  }
}
