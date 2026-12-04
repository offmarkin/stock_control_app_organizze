import 'base_viewmodel.dart';
import 'categoria_viewmodel.dart';
import 'cliente_viewmodel.dart';
import 'fornecedor_viewmodel.dart';
import 'pedido_viewmodel.dart';
import 'produto_viewmodel.dart';

/// ViewModel da Home: coordena o carregamento inicial (e o "puxar para
/// atualizar") de todas as listas usadas pelo app, para que a View não precise
/// conhecer cada ViewModel nem decidir o que carregar.
///
/// Cada ViewModel continua dono do seu estado e do seu `errorMessage`; este só
/// dispara os comandos de carga.
class HomeViewModel extends BaseViewModel {
  HomeViewModel(
    this._produtoVm,
    this._pedidoVm,
    this._categoriaVm,
    this._fornecedorVm,
    this._clienteVm,
  );

  final ProdutoViewModel _produtoVm;
  final PedidoViewModel _pedidoVm;
  final CategoriaViewModel _categoriaVm;
  final FornecedorViewModel _fornecedorVm;
  final ClienteViewModel _clienteVm;

  /// Busca na API todas as listas usadas pelo app, em paralelo.
  Future<bool> carregarTudo() => executar(() async {
        await Future.wait<bool>([
          _produtoVm.carregar(),
          _pedidoVm.carregar(),
          _categoriaVm.carregar(),
          _fornecedorVm.carregar(),
          _clienteVm.carregar(),
        ]);
      });
}
