import '../models/json_utils.dart';
import '../models/pedido.dart';
import '../services/pedido_service.dart';
import 'base_repository.dart';

/// Acesso aos dados de pedidos (`/pedidos`).
class PedidoRepository extends BaseRepository {
  PedidoRepository(this._service);

  final PedidoService _service;

  Future<List<Pedido>> listar() async {
    final resposta = await enviar(_service.listar);
    return lista(resposta).map(Pedido.fromJson).toList();
  }

  /// Lê o pedido com itens e total calculados pelo servidor.
  Future<Pedido> buscarPorId(int id) async {
    final resposta = await enviar(() => _service.buscarPorId(id));
    return Pedido.fromJson(objeto(resposta));
  }

  /// POST /pedidos: o pedido nasce ABERTO e com total 0.
  Future<Pedido> criar({
    required int clienteId,
    required DateTime data,
  }) async {
    final corpo = <String, dynamic>{
      'dataPedido': dataParaApi(data),
      'clienteId': clienteId,
    };
    final resposta = await enviar(() => _service.criar(corpo));
    return Pedido.fromJson(objeto(resposta));
  }

  /// PATCH /pedidos/{id}/cancelar (só pedidos ABERTO).
  Future<Pedido> cancelar(int id) async {
    final resposta = await enviar(() => _service.cancelar(id));
    return Pedido.fromJson(objeto(resposta));
  }

  Future<void> excluir(int id) async {
    await enviar(() => _service.excluir(id));
  }
}
