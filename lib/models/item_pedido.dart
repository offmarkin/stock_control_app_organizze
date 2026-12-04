import 'json_utils.dart';

/// Item de um pedido.
///
/// `fromJson` lê o `ItemPedidoResponseDTO`: id, quantidade, precoUnitario,
/// pedidoId, produtoId.
/// `toJson` gera o `ItemPedidoRequestDTO`: quantidade, pedidoId, produtoId
/// (o preço unitário é fixado pelo servidor no momento da compra).
class ItemPedido {
  const ItemPedido({
    this.id,
    required this.quantidade,
    this.precoUnitario = 0,
    this.pedidoId,
    this.produtoId,
  });

  final int? id;
  final int quantidade;
  final double precoUnitario;
  final int? pedidoId;
  final int? produtoId;

  /// Subtotal da linha (preço unitário x quantidade), arredondado a centavos.
  double get subtotal => ((precoUnitario * quantidade) * 100).round() / 100;

  factory ItemPedido.fromJson(Map<String, dynamic> json) => ItemPedido(
    id: asInt(json['id']),
    quantidade: asInt(json['quantidade']) ?? 0,
    precoUnitario: asDouble(json['precoUnitario']),
    pedidoId: asInt(json['pedidoId']),
    produtoId: asInt(json['produtoId']),
  );

  Map<String, dynamic> toJson() => {
    'quantidade': quantidade,
    'pedidoId': pedidoId,
    'produtoId': produtoId,
  };
}