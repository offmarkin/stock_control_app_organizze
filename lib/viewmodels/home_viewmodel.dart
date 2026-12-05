import '../repositories/pedido_repository.dart';
import '../repositories/produto_repository.dart';
import 'base_viewmodel.dart';

/// ViewModel da Home: dispara o carregamento inicial (e o "puxar para
/// atualizar") dos dados que os contadores do painel usam, para que a View não
/// precise saber o que carregar.
///
/// Não depende de outros ViewModels: pede os dados aos repositórios, que
/// guardam o resultado em cache e avisam quem observa (ProdutoViewModel e
/// PedidoViewModel, que alimentam os contadores). As demais listas
/// (categorias, fornecedores, clientes) são carregadas pelas telas que as usam.
///
/// O [errorMessage] daqui é o erro do painel, independente do erro das outras
/// telas.
class HomeViewModel extends BaseViewModel {
  HomeViewModel(this._produtoRepo, this._pedidoRepo);

  final ProdutoRepository _produtoRepo;
  final PedidoRepository _pedidoRepo;

  /// Busca na API produtos e pedidos, em paralelo.
  Future<bool> carregarTudo() => executar(() async {
        await Future.wait<Object>([
          _produtoRepo.listar(),
          _pedidoRepo.listar(),
        ]);
      });
}
