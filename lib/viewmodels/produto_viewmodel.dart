import 'dart:async';
import 'dart:collection';

import '../models/categoria.dart';
import '../models/produto.dart';
import '../repositories/produto_repository.dart';
import '../utils/texto.dart';
import 'base_viewmodel.dart';
import 'erro_de_validacao.dart';

/// Estado e comandos dos produtos.
///
/// A fonte da verdade da lista é o [ProdutoRepository]. Este ViewModel começa
/// com o que o repositório já tem em cache e acompanha o stream dele; assim,
/// quando outro fluxo (Estoque, Novo pedido, Home) recarrega os produtos, as
/// telas que observam este ViewModel atualizam sozinhas, sem que os ViewModels
/// precisem se conhecer.
class ProdutoViewModel extends BaseViewModel {
  ProdutoViewModel(this._repo) {
    _produtos = _ordenados(_repo.emCache);
    _assinatura = _repo.produtos.listen((lista) {
      _produtos = _ordenados(lista);
      notifyListeners();
    });
  }

  final ProdutoRepository _repo;
  late final StreamSubscription<List<Produto>> _assinatura;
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

  // ------------------------------------------------------- validação (View)
  //
  // A View liga o `validator:` de cada campo a um destes métodos. Cada um
  // devolve a mensagem de erro, ou null quando o valor é válido. As regras
  // (tamanho do SKU, preço não negativo) vêm do Model [Produto].

  String? validarNome(String? valor) => obrigatorio(valor, 'O nome');

  String? validarSku(String? valor) {
    final vazio = obrigatorio(valor, 'O SKU');
    if (vazio != null) return vazio;
    if (!Produto.skuValido(valor!)) {
      return 'O SKU deve ter no máximo ${Produto.skuTamanhoMaximo} caracteres.';
    }
    return null;
  }

  String? validarPreco(String? valor) {
    final vazio = obrigatorio(valor, 'O preço');
    if (vazio != null) return vazio;
    final numero = Texto.lerPreco(valor!);
    if (numero == null) return 'Informe um valor válido (ex: 19,90).';
    if (!Produto.precoValido(numero)) return 'O preço não pode ser negativo.';
    return null;
  }

  String? validarQuantidade(String? valor) => inteiroMinimo(valor, minimo: 0);

  String? validarCategoria(Categoria? categoria) =>
      categoria == null ? 'Selecione uma categoria.' : null;

  // ----------------------------------------------------------------- comandos

  Future<bool> carregar() => executar(() async {
    _produtos = _ordenados(await _repo.listar());
  });

  void buscar(String texto) {
    _busca = texto;
    notifyListeners();
  }

  /// Cria (id nulo) ou atualiza (id preenchido) a partir dos textos digitados
  /// no formulário e recarrega a lista. É este ViewModel quem converte os textos
  /// e monta o [Produto]; a View só entrega o que o usuário digitou.
  Future<bool> salvar({
    int? id,
    required String nome,
    required String sku,
    required String preco,
    required String quantidade,
    required String unidadeMedida,
    required Categoria? categoria,
  }) => executar(() async {
    if (categoria == null) {
      throw const ErroDeValidacao('Selecione uma categoria.');
    }
    final produto = Produto(
      id: id,
      nome: nome.trim(),
      sku: sku.trim(),
      preco: lerPreco(preco),
      quantidade: lerInteiro(quantidade),
      categoria: categoria,
      unidadeMedida: unidadeMedida,
    );
    if (produto.id == null) {
      await _repo.criar(produto);
    } else {
      await _repo.atualizar(produto);
    }
    _produtos = _ordenados(await _repo.listar());
  });

  /// Exclui com remoção imediata da lista (necessário para o `Dismissible`).
  /// Se a API recusar (ex.: produto já usado em pedidos), o item volta.
  Future<bool> excluir(Produto produto) => excluirOtimista(
    lista: _produtos,
    item: produto,
    chamadaApi: () => _repo.excluir(produto.id!),
  );

  @override
  void dispose() {
    _assinatura.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------------ helpers

  List<Produto> _ordenados(Iterable<Produto> itens) => itens.toList()
    ..sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));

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
