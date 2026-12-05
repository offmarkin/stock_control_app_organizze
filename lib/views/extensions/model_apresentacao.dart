import '../../models/cliente.dart';
import '../../models/enums.dart';
import '../../models/fornecedor.dart';
import '../../utils/formatters.dart';

/// Extensões de APRESENTAÇÃO dos Models: máscaras e textos de tela.
///
/// Ficam no lado da View de propósito: o Model guarda dados e regras de
/// negócio; como mostrar esses dados ao usuário (máscara de CPF, rótulos em
/// português) é decisão da interface. Importe este arquivo nas telas que
/// precisarem.

extension ClienteApresentacao on Cliente {
  /// "12345678909" -> "123.456.789-09".
  String get cpfFormatado => Formatters.cpf(cpf);

  /// Texto curto para identificar o cliente nas telas (a API não tem nome).
  String get rotulo => 'CPF $cpfFormatado';
}

extension FornecedorApresentacao on Fornecedor {
  /// "12345678000199" -> "12.345.678/0001-99".
  String get cnpjFormatado => Formatters.cnpj(cnpj);
}

extension StatusPedidoApresentacao on StatusPedido {
  String get label {
    switch (this) {
      case StatusPedido.aberto:
        return 'Aberto';
      case StatusPedido.pago:
        return 'Pago';
      case StatusPedido.cancelado:
        return 'Cancelado';
      case StatusPedido.desconhecido:
        return 'Desconhecido';
    }
  }
}

extension MetodoPagamentoApresentacao on MetodoPagamento {
  /// Se a API ganhar DINHEIRO: adicione `dinheiro('DINHEIRO')` ao enum e
  /// `case MetodoPagamento.dinheiro: return 'Dinheiro';` aqui.
  String get label {
    switch (this) {
      case MetodoPagamento.pix:
        return 'PIX';
      case MetodoPagamento.cartaoCredito:
        return 'Cartão de crédito';
      case MetodoPagamento.cartaoDebito:
        return 'Cartão de débito';
      case MetodoPagamento.boleto:
        return 'Boleto';
    }
  }
}

extension StatusPagamentoApresentacao on StatusPagamento {
  String get label {
    switch (this) {
      case StatusPagamento.pendente:
        return 'Pendente';
      case StatusPagamento.confirmado:
        return 'Confirmado';
      case StatusPagamento.recusado:
        return 'Recusado';
    }
  }
}
