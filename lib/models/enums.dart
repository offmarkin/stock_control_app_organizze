/// Enums de domínio. Os valores `apiValue` são exatamente os nomes dos enums
/// Java (`StatusPedido`, `MetodoPagamento`, `StatusPagamento`).
///
/// Os textos de tela (labels em português) NÃO ficam aqui: estão em
/// `views/extensions/model_apresentacao.dart`.

/// Status do pedido (enum `StatusPedido` da API).
enum StatusPedido {
  aberto('ABERTO'),
  pago('PAGO'),
  cancelado('CANCELADO'),

  /// Valor não reconhecido (mantém o app funcionando se a API ganhar novos status).
  desconhecido('DESCONHECIDO');

  const StatusPedido(this.apiValue);

  final String apiValue;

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
///   dinheiro('DINHEIRO'),
/// (e o texto correspondente em `views/extensions/model_apresentacao.dart`).
enum MetodoPagamento {
  pix('PIX'),
  cartaoCredito('CARTAO_CREDITO'),
  cartaoDebito('CARTAO_DEBITO'),
  boleto('BOLETO');

  const MetodoPagamento(this.apiValue);

  final String apiValue;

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
  pendente('PENDENTE'),
  confirmado('CONFIRMADO'),
  recusado('RECUSADO');

  const StatusPagamento(this.apiValue);

  final String apiValue;

  static StatusPagamento? fromApi(String? valor) {
    final v = valor?.toUpperCase();
    for (final s in StatusPagamento.values) {
      if (s.apiValue == v) return s;
    }
    return null;
  }
}