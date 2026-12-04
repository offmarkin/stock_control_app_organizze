import 'dart:collection';

import '../models/enums.dart';
import '../models/pagamento.dart';
import '../models/pedido.dart';
import '../repositories/pagamento_repository.dart';
import '../repositories/pedido_repository.dart';
import 'base_viewmodel.dart';

/// Estado e comandos da lista de pedidos (listagem, cancelamento e pagamento).
/// O fluxo de criação de um pedido novo fica em `NovoPedidoViewModel`.
class PedidoViewModel extends BaseViewModel {
  PedidoViewModel(this._pedidoRepo, this._pagamentoRepo);

  final PedidoRepository _pedidoRepo;
  final PagamentoRepository _pagamentoRepo;
  List<Pedido> _pedidos = [];

  UnmodifiableListView<Pedido> get pedidos => UnmodifiableListView(_pedidos);

  /// Versão mais recente do pedido [id] na lista carregada (null se não existir).
  /// A lista é recarregada após cada ação, então as telas de detalhe usam isto
  /// para sempre mostrar o estado atual do pedido.
  Pedido? pedidoPorId(int? id) {
    if (id == null) return null;
    for (final p in _pedidos) {
      if (p.id == id) return p;
    }
    return null;
  }

  // Contadores da Home.
  int get totalPedidos => _pedidos.length;
  int get totalAbertos =>
      _pedidos.where((p) => p.status == StatusPedido.aberto).length;

  /// Carrega os pedidos (mais recentes primeiro).
  Future<bool> carregar() => executar(() async {
    await _recarregarLista();
  });

  /// PATCH /pedidos/{id}/cancelar. Só vale para pedidos ABERTO.
  Future<bool> cancelar(Pedido pedido) => executar(() async {
    await _pedidoRepo.cancelar(pedido.id!);
    await _recarregarLista();
  });

  /// Paga um pedido ABERTO com o [metodo] escolhido.
  Future<bool> pagar(Pedido pedido, MetodoPagamento metodo) =>
      executar(() async {
        await registrarPagamento(pedido.id!, metodo);
      });

  /// Registra o pagamento de um pedido. Lança `ApiException` se a API recusar.
  ///
  /// Antes de pagar, busca o pedido de novo para usar o `valorTotal` exato do
  /// servidor: a API exige que `valorPago` seja IGUAL ao total do pedido.
  /// Método público porque o `NovoPedidoViewModel` também o utiliza.
  Future<void> registrarPagamento(int pedidoId, MetodoPagamento metodo) async {
    final atual = await _pedidoRepo.buscarPorId(pedidoId);
    await _pagamentoRepo.registrar(
      Pagamento(
        pedidoId: pedidoId,
        valorPago: atual.valorTotal,
        metodoPagamento: metodo,
        dataConfirmacao: DateTime.now(),
      ),
    );
    await _recarregarLista();
    // Quando chamado por outro ViewModel o `executar` daqui não roda, então
    // avisamos a lista de pedidos manualmente.
    notifyListeners();
  }

  Future<void> _recarregarLista() async {
    final lista = await _pedidoRepo.listar();
    lista.sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
    _pedidos = lista;
  }
}