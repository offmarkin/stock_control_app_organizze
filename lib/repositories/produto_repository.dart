import '../models/produto.dart';
import '../services/produto_service.dart';
import 'base_repository.dart';

/// Acesso aos dados de produtos (`/produtos`).
class ProdutoRepository extends BaseRepository {
  ProdutoRepository(this._service);

  final ProdutoService _service;

  Future<List<Produto>> listar() async {
    final resposta = await enviar(_service.listar);
    return lista(resposta).map(Produto.fromJson).toList();
  }

  Future<Produto> buscarPorId(int id) async {
    final resposta = await enviar(() => _service.buscarPorId(id));
    return Produto.fromJson(objeto(resposta));
  }

  Future<Produto> criar(Produto produto) async {
    final resposta = await enviar(() => _service.criar(produto.toJson()));
    return Produto.fromJson(objeto(resposta));
  }

  Future<Produto> atualizar(Produto produto) async {
    final id = exigirId(produto.id, 'Produto');
    final resposta = await enviar(
      () => _service.atualizar(id, produto.toJson()),
    );
    return Produto.fromJson(objeto(resposta));
  }

  /// PATCH /produtos/{id}/preco?novoPreco=...
  Future<Produto> atualizarPreco(int id, double novoPreco) async {
    final resposta = await enviar(() => _service.atualizarPreco(id, novoPreco));
    return Produto.fromJson(objeto(resposta));
  }

  Future<void> excluir(int id) async {
    await enviar(() => _service.excluir(id));
  }
}
