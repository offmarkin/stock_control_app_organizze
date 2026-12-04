import 'dart:collection';

import '../models/estoque.dart';
import '../models/produto.dart';
import '../repositories/api_exception.dart';
import '../repositories/estoque_repository.dart';
import 'base_viewmodel.dart';
import 'produto_viewmodel.dart';

/// Estado e comandos do estoque.
///
/// - O SALDO de cada produto vem de [ProdutoViewModel] (campo `quantidade`).
/// - Os LOTES (entradas) vêm de `/estoques` e ficam aqui.
/// Depois de qualquer alteração de lote o saldo é recarregado, então a tela de
/// Estoque, a lista de Produtos e os contadores da Home atualizam juntos.
class EstoqueViewModel extends BaseViewModel {
  EstoqueViewModel(this._repo, this._produtoVm);

  final EstoqueRepository _repo;
  final ProdutoViewModel _produtoVm;
  List<Estoque> _lotes = [];
  bool _somenteAlertas = false;

  UnmodifiableListView<Estoque> get lotes => UnmodifiableListView(_lotes);

  /// Filtro "Somente alertas" da tela de Estoque.
  bool get somenteAlertas => _somenteAlertas;

  void definirSomenteAlertas(bool valor) {
    if (_somenteAlertas == valor) return;
    _somenteAlertas = valor;
    notifyListeners();
  }

  /// Produtos prontos para a tela de Estoque: menor saldo primeiro (os itens
  /// críticos ficam no topo) e, se o filtro estiver ligado, só os em alerta
  /// (zerados ou com estoque baixo).
  List<Produto> get produtosPorSaldo {
    final lista = [..._produtoVm.produtos]
      ..sort((a, b) => a.quantidade.compareTo(b.quantidade));
    return _somenteAlertas ? lista.where((p) => p.emAlerta).toList() : lista;
  }

  /// Lotes registrados para um produto.
  List<Estoque> lotesDoProduto(int? produtoId) =>
      _lotes.where((l) => l.produtoId == produtoId).toList();

  /// Menor quantidade aceita no formulário de lote: uma entrada nova precisa
  /// de pelo menos 1 unidade (regra da API); o ajuste de um lote existente
  /// pode zerá-lo.
  int quantidadeMinimaDoLote({required bool novaEntrada}) =>
      novaEntrada ? 1 : 0;

  /// Carrega saldos (produtos) e lotes.
  Future<bool> carregar() => executar(() async {
    await _recarregarTudo();
  });

  /// POST /estoques: registra uma nova entrada e soma ao saldo do produto.
  Future<bool> registrarEntrada(Estoque entrada) => executar(() async {
    await _repo.registrarEntrada(entrada);
    await _recarregarTudo();
  });

  /// PUT /estoques/{id}: ajusta um lote existente.
  Future<bool> atualizarLote(Estoque lote) => executar(() async {
    await _repo.atualizar(lote);
    await _recarregarTudo();
  });

  /// DELETE /estoques/{id}: a API recusa se o saldo global ficaria negativo.
  Future<bool> excluirLote(Estoque lote) => executar(() async {
    await _repo.excluir(lote.id!);
    await _recarregarTudo();
  });

  Future<void> _recarregarTudo() async {
    final okProdutos = await _produtoVm.carregar();
    if (!okProdutos) {
      throw ApiException(
          _produtoVm.errorMessage ?? 'Não foi possível carregar os produtos.');
    }
    _lotes = await _repo.listar();
  }
}