import 'dart:async';

import '../models/json_utils.dart';
import '../models/pedido.dart';
import '../services/pedido_service.dart';
import 'base_repository.dart';

/// Acesso aos dados de pedidos (`/pedidos`).
///
/// É a FONTE DA VERDADE da lista de pedidos: guarda em cache a última lista
/// lida da API e avisa, pelo stream [pedidos], sempre que ela é recarregada.
/// Assim quem muda um pedido (pagar, cancelar, novo pedido) só pede para
/// recarregar, e todo ViewModel que observa a lista é atualizado, sem que os
/// ViewModels precisem se conhecer.
class PedidoRepository extends BaseRepository {
  PedidoRepository(this._service);

  final PedidoService _service;
  final StreamController<List<Pedido>> _atualizacoes =
      StreamController<List<Pedido>>.broadcast();
  List<Pedido> _cache = const [];

  /// Última lista lida da API (vazia se ainda não foi carregada).
  List<Pedido> get emCache => List.unmodifiable(_cache);

  /// Emite a lista nova sempre que ela é recarregada.
  Stream<List<Pedido>> get pedidos => _atualizacoes.stream;

  /// Lê a lista na API, atualiza o cache e avisa quem observa [pedidos].
  Future<List<Pedido>> listar() async {
    final resposta = await enviar(_service.listar);
    final itens = lista(resposta).map(Pedido.fromJson).toList();
    _cache = List.of(itens);
    if (!_atualizacoes.isClosed) _atualizacoes.add(emCache);
    return itens;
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

  /// Encerra o stream (chamado quando o app é descartado).
  void dispose() {
    _atualizacoes.close();
  }
}
