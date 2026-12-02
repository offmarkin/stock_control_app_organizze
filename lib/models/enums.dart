/// Enums de domínio. Os valores `apiValue` são exatamente os nomes dos enums
/// Java (`StatusPedido`, `MetodoPagamento`, `StatusPagamento`).

/// Status do pedido (enum `StatusPedido` da API).
enum StatusPedido {
  aberto('ABERTO', 'Aberto'),
  pago('PAGO', 'Pago'),
  cancelado('CANCELADO', 'Cancelado'),

  /// Valor não reconhecido (mantém o app funcionando se a API ganhar novos status).
  desconhecido('DESCONHECIDO', 'Desconhecido');

  const StatusPedido(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static StatusPedido fromApi(String? valor) {
    final v = valor?.toUpperCase();
    return StatusPedido.values.firstWhere(
          (s) => s.apiValue == v,
      orElse: () => StatusPedido.desconhecido,
    );
  }
}

/// Método de pagamento (enum `MetodoPagamento` da API).
///
/// ATENÇÃO: a API atual aceita apenas estes 4 valores. Se quiser oferecer
/// DINHEIRO, adicione `DINHEIRO` ao enum Java e uma linha aqui:
///   dinheiro('DINHEIRO', 'Dinheiro'),
enum MetodoPagamento {
  pix('PIX', 'PIX'),
  cartaoCredito('CARTAO_CREDITO', 'Cartão de crédito'),
  cartaoDebito('CARTAO_DEBITO', 'Cartão de débito'),
  boleto('BOLETO', 'Boleto');

  const MetodoPagamento(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static MetodoPagamento? fromApi(String? valor) {
    final v = valor?.toUpperCase();
    for (final m in MetodoPagamento.values) {
      if (m.apiValue == v) return m;
    }
    return null;
  }
}

/// Status do pagamento (enum `StatusPagamento` da API).
enum StatusPagamento {
  pendente('PENDENTE', 'Pendente'),
  confirmado('CONFIRMADO', 'Confirmado'),
  recusado('RECUSADO', 'Recusado');

  const StatusPagamento(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static StatusPagamento? fromApi(String? valor) {
    final v = valor?.toUpperCase();
    for (final s in StatusPagamento.values) {
      if (s.apiValue == v) return s;
    }
    return null;
  }
}