import 'cliente.dart';
import 'enums.dart';
import 'item_pedido.dart';
import 'json_utils.dart';

/// Pedido.
///
/// `fromJson` lê o `PedidoResponseDTO`: idPedido, dataPedido, status,
/// valorTotal, cliente (aninhado) e itens (lista).
/// `toJson` gera o `PedidoRequestDTO`: dataPedido (yyyy-MM-dd) e clienteId.
class Pedido {
  const Pedido({
    this.id,
    this.dataPedido,
    this.status = StatusPedido.aberto,
    this.valorTotal = 0,
    this.cliente,
    this.itens = const [],
  });

  /// Vem do campo `idPedido` do JSON.
  final int? id;
  final DateTime? dataPedido;
  final StatusPedido status;
  final double valorTotal;
  final Cliente? cliente;
  final List<ItemPedido> itens;

  bool get aberto => status == StatusPedido.aberto;

  /// Só um pedido ABERTO com valor a pagar pode receber pagamento
  /// (a API exige pedido aberto e `valorPago` igual ao total).
  bool get podeSerPago => aberto && valorTotal > 0;

  factory Pedido.fromJson(Map<String, dynamic> json) {
    final clienteJson = asMap(json['cliente']);
    return Pedido(
      id: asInt(json['idPedido']),
      dataPedido: parseData(json['dataPedido']),
      status: StatusPedido.fromApi(json['status']?.toString()),
      valorTotal: asDouble(json['valorTotal']),
      cliente: clienteJson == null ? null : Cliente.fromJson(clienteJson),
      itens: asMapList(json['itens']).map(ItemPedido.fromJson).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'dataPedido': dataParaApi(dataPedido ?? DateTime.now()),
    'clienteId': cliente?.id,
  };
}