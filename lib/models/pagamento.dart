import 'enums.dart';
import 'json_utils.dart';

/// Pagamento de um pedido.
///
/// `fromJson` lê o `PagamentoResponseDTO`: idPagamento, metodoPagamento,
/// dataConfirmacao, statusPagamento, valorPago, pedidoId.
/// `toJson` gera o `PagamentoRequestDTO`: pedidoId, valorPago, metodoPagamento,
/// dataConfirmacao.
///
/// Regras da API: o pedido precisa estar ABERTO e `valorPago` deve ser
/// exatamente igual ao `valorTotal` do pedido.
class Pagamento {
  const Pagamento({
    this.id,
    required this.pedidoId,
    required this.valorPago,
    required this.metodoPagamento,
    this.dataConfirmacao,
    this.statusPagamento,
  });

  /// Vem do campo `idPagamento` do JSON.
  final int? id;
  final int pedidoId;
  final double valorPago;
  final MetodoPagamento metodoPagamento;
  final DateTime? dataConfirmacao;
  final StatusPagamento? statusPagamento;

  factory Pagamento.fromJson(Map<String, dynamic> json) => Pagamento(
    id: asInt(json['idPagamento']),
    pedidoId: asInt(json['pedidoId']) ?? 0,
    valorPago: asDouble(json['valorPago']),
    metodoPagamento: MetodoPagamento.fromApi(
        json['metodoPagamento']?.toString()) ??
        MetodoPagamento.pix,
    dataConfirmacao: parseData(json['dataConfirmacao']),
    statusPagamento:
    StatusPagamento.fromApi(json['statusPagamento']?.toString()),
  );

  Map<String, dynamic> toJson() => {
    'pedidoId': pedidoId,
    'valorPago': valorPago,
    'metodoPagamento': metodoPagamento.apiValue,
    'dataConfirmacao': dataParaApi(dataConfirmacao ?? DateTime.now()),
  };
}