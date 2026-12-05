import 'dart:async';

import '../models/produto.dart';
import '../services/produto_service.dart';
import 'base_repository.dart';

/// Acesso aos dados de produtos (`/produtos`).
///
/// É a FONTE DA VERDADE dos produtos: guarda em cache a última lista lida da
/// API e avisa, pelo stream [produtos], sempre que ela muda. Assim os
/// ViewModels não precisam se conhecer: quem altera o estoque (Novo pedido,
/// Estoque...) só pede ao repositório para atualizar, e todo ViewModel que
/// observa a lista recebe o resultado.
class ProdutoRepository extends BaseRepository {
  ProdutoRepository(this._service);

  final ProdutoService _service;
  final StreamController<List<Produto>> _atualizacoes =
      StreamController<List<Produto>>.broadcast();
  List<Produto> _cache = const [];

  /// Última lista lida da API (vazia se ainda não foi carregada).
  List<Produto> get emCache => List.unmodifiable(_cache);

  /// Emite a lista nova sempre que ela muda (recarga ou exclusão).
  Stream<List<Produto>> get produtos => _atualizacoes.stream;

  /// Lê a lista na API, atualiza o cache e avisa quem observa [produtos].
  Future<List<Produto>> listar() async {
    final resposta = await enviar(_service.listar);
    final itens = lista(resposta).map(Produto.fromJson).toList();
    _guardar(itens);
    return itens;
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

  /// DELETE /produtos/{id}. Depois de excluído, o produto também sai do cache.
  Future<void> excluir(int id) async {
    await enviar(() => _service.excluir(id));
    _guardar(_cache.where((p) => p.id != id).toList());
  }

  /// Encerra o stream (chamado quando o app é descartado).
  void dispose() {
    _atualizacoes.close();
  }

  void _guardar(List<Produto> itens) {
    _cache = List.of(itens);
    if (!_atualizacoes.isClosed) _atualizacoes.add(emCache);
  }
}
