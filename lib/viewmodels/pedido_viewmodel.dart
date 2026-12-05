import 'dart:async';
import 'dart:collection';

import '../models/enums.dart';
import '../models/pedido.dart';
import '../repositories/pedido_repository.dart';
import '../usecases/pagar_pedido_use_case.dart';
import 'base_viewmodel.dart';

/// Estado e comandos da lista de pedidos (listagem, cancelamento e pagamento).
/// O fluxo de criação de um pedido novo fica em `NovoPedidoViewModel`.
///
/// A fonte da verdade da lista é o [PedidoRepository]: este ViewModel começa
/// com o cache dele e acompanha o stream, então um pagamento feito no fluxo de
/// Novo pedido também atualiza esta lista sem os ViewModels se conhecerem.
class PedidoViewModel extends BaseViewModel {
  PedidoViewModel(this._pedidoRepo, this._pagarPedido) {
    _pedidos = _ordenados(_pedidoRepo.emCache);
    _assinatura = _pedidoRepo.pedidos.listen((lista) {
      _pedidos = _ordenados(lista);
      notifyListeners();
    });
  }

  final PedidoRepository _pedidoRepo;
  final PagarPedidoUseCase _pagarPedido;
  late final StreamSubscription<List<Pedido>> _assinatura;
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
    _pedidos = _ordenados(await _pedidoRepo.listar());
  });

  /// PATCH /pedidos/{id}/cancelar. Só vale para pedidos ABERTO.
  Future<bool> cancelar(Pedido pedido) => executar(() async {
    await _pedidoRepo.cancelar(pedido.id!);
    _pedidos = _ordenados(await _pedidoRepo.listar());
  });

  /// Paga um pedido ABERTO com o [metodo] escolhido (regra no caso de uso).
  Future<bool> pagar(Pedido pedido, MetodoPagamento metodo) =>
      executar(() async {
        await _pagarPedido(pedido.id!, metodo);
        _pedidos = _ordenados(_pedidoRepo.emCache);
      });

  @override
  void dispose() {
    _assinatura.cancel();
    super.dispose();
  }

  /// Mais recentes primeiro.
  List<Pedido> _ordenados(Iterable<Pedido> itens) => itens.toList()
    ..sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
}
