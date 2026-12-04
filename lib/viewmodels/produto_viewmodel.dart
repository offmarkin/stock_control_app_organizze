import 'dart:collection';

import '../models/produto.dart';
import '../repositories/produto_repository.dart';
import 'base_viewmodel.dart';

/// Estado e comandos dos produtos.
///
/// É a "fonte da verdade" de produtos/saldos do app: Home (contadores), tela de
/// Estoque e Novo Pedido leem desta mesma lista. Como todas observam este
/// ViewModel, qualquer alteração aqui atualiza as demais telas sozinha.
class ProdutoViewModel extends BaseViewModel {
  ProdutoViewModel(this._repo);

  final ProdutoRepository _repo;
  List<Produto> _produtos = [];
  String _busca = '';

  // ---------------------------------------------------------------- leitura

  UnmodifiableListView<Produto> get produtos => UnmodifiableListView(_produtos);

  String get busca => _busca;

  /// Lista filtrada pelo texto da busca (ignora maiúsculas e acentos).
  List<Produto> get produtosFiltrados {
    final termo = _normalizar(_busca);
    if (termo.isEmpty) return List.of(_produtos);
    return _produtos.where((p) => _normalizar(p.nome).contains(termo)).toList();
  }

  // Contadores da Home.
  int get totalProdutos => _produtos.length;
  int get totalZerados => _produtos.where((p) => p.zerado).length;
  int get totalEstoqueBaixo => _produtos.where((p) => p.estoqueBaixo).length;
  int get totalEmAlerta => _produtos.where((p) => p.emAlerta).length;

  /// Produto com o [id] informado na lista carregada (null se não existir).
  Produto? produtoPorId(int? id) {
    if (id == null) return null;
    for (final p in _produtos) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Nome do produto pelo id (usado para exibir itens de pedido, que só trazem o id).
  String nomeDoProduto(int? id) {
    final produto = produtoPorId(id);
    if (produto != null) return produto.nome;
    return id == null ? 'Produto' : 'Produto #$id';
  }

  // ----------------------------------------------------------------- comandos

  Future<bool> carregar() => executar(() async {
    _produtos = await _repo.listar();
    _ordenar();
  });

  void buscar(String texto) {
    _busca = texto;
    notifyListeners();
  }

  /// Cria (id nulo) ou atualiza (id preenchido) e recarrega a lista.
  Future<bool> salvar(Produto produto) => executar(() async {
    if (produto.id == null) {
      await _repo.criar(produto);
    } else {
      await _repo.atualizar(produto);
    }
    _produtos = await _repo.listar();
    _ordenar();
  });

  /// Exclui com remoção imediata da lista (necessário para o `Dismissible`).
  /// Se a API recusar (ex.: produto já usado em pedidos), o item volta.
  Future<bool> excluir(Produto produto) => excluirOtimista(
    lista: _produtos,
    item: produto,
    chamadaApi: () => _repo.excluir(produto.id!),
  );

  // ------------------------------------------------------------------ helpers

  void _ordenar() => _produtos
      .sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));

  static const String _comAcento = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  static const String _semAcento = 'aaaaaeeeeiiiiooooouuuucn';

  String _normalizar(String texto) {
    var t = texto.trim().toLowerCase();
    for (var i = 0; i < _comAcento.length; i++) {
      t = t.replaceAll(_comAcento[i], _semAcento[i]);
    }
    return t;
  }
}