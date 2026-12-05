import '../models/enums.dart';
import '../models/pagamento.dart';
import '../repositories/pagamento_repository.dart';
import '../repositories/pedido_repository.dart';

/// Caso de uso: pagar um pedido.
///
/// Esta lógica é usada por dois ViewModels (a lista de Pedidos e o fluxo de
/// Novo pedido). Em vez de um ViewModel chamar o outro, os dois chamam este
/// caso de uso, que só conversa com repositórios (camada de dados).
///
/// Passos:
///  1. busca o pedido de novo, para usar o `valorTotal` EXATO do servidor (a API
///     exige que `valorPago` seja IGUAL ao total do pedido);
///  2. registra o pagamento;
///  3. recarrega a lista de pedidos no [PedidoRepository], que avisa todos os
///     ViewModels que observam a lista.
///
/// Lança `ApiException` se a API recusar algum passo.
class PagarPedidoUseCase {
  PagarPedidoUseCase(this._pedidoRepo, this._pagamentoRepo);

  final PedidoRepository _pedidoRepo;
  final PagamentoRepository _pagamentoRepo;

  Future<void> call(int pedidoId, MetodoPagamento metodo) async {
    final atual = await _pedidoRepo.buscarPorId(pedidoId);
    await _pagamentoRepo.registrar(
      Pagamento(
        pedidoId: pedidoId,
        valorPago: atual.valorTotal,
        metodoPagamento: metodo,
        dataConfirmacao: DateTime.now(),
      ),
    );
    await _pedidoRepo.listar();
  }
}
