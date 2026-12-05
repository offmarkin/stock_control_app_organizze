import 'dart:async';
import 'dart:collection';

import '../models/estoque.dart';
import '../models/fornecedor.dart';
import '../models/produto.dart';
import '../repositories/estoque_repository.dart';
import '../repositories/produto_repository.dart';
import 'base_viewmodel.dart';
import 'erro_de_validacao.dart';

/// Estado e comandos do estoque.
///
/// - O SALDO de cada produto vem do [ProdutoRepository] (campo `quantidade`).
/// - Os LOTES (entradas) vêm de `/estoques` e ficam aqui.
/// Depois de qualquer alteração de lote o saldo é recarregado no repositório de
/// produtos, que avisa quem observa a lista: a tela de Estoque, a lista de
/// Produtos e os contadores da Home atualizam juntos, sem que os ViewModels se
/// conheçam.
class EstoqueViewModel extends BaseViewModel {
  EstoqueViewModel(this._repo, this._produtoRepo) {
    _produtos = List.of(_produtoRepo.emCache);
    _assinatura = _produtoRepo.produtos.listen((lista) {
      _produtos = List.of(lista);
      notifyListeners();
    });
  }

  final EstoqueRepository _repo;
  final ProdutoRepository _produtoRepo;
  late final StreamSubscription<List<Produto>> _assinatura;
  List<Produto> _produtos = [];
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
    final lista = [..._produtos]
      ..sort((a, b) => a.quantidade.compareTo(b.quantidade));
    return _somenteAlertas ? lista.where((p) => p.emAlerta).toList() : lista;
  }

  /// Lotes registrados para um produto.
  List<Estoque> lotesDoProduto(int? produtoId) =>
      _lotes.where((l) => l.produtoId == produtoId).toList();

  // ------------------------------------------------------- validação (View)
  //
  // A View liga o `validator:` de cada campo a um destes métodos. O mínimo da
  // quantidade vem do Model [Estoque].

  /// Quantidade do lote: entrada nova exige pelo menos 1; o ajuste de um lote
  /// existente pode zerá-lo.
  String? validarQuantidade(String? valor, {required bool novaEntrada}) =>
      inteiroMinimo(
        valor,
        minimo: Estoque.quantidadeMinimaPermitida(novaEntrada: novaEntrada),
      );

  String? validarQuantidadeMinima(String? valor) =>
      inteiroMinimo(valor, minimo: 0, campo: 'A quantidade mínima');

  String? validarLocalizacao(String? valor) =>
      obrigatorio(valor, 'A localização');

  String? validarNotaFiscal(String? valor) =>
      obrigatorio(valor, 'A nota fiscal');

  String? validarFornecedor(Fornecedor? fornecedor) =>
      fornecedor == null ? 'Selecione o fornecedor.' : null;

  // ----------------------------------------------------------------- comandos

  /// Carrega saldos (produtos) e lotes.
  Future<bool> carregar() => executar(() async {
    await _recarregarTudo();
  });

  /// Registra uma nova entrada (POST /estoques, soma ao saldo do produto) ou,
  /// quando [loteId] vem preenchido, ajusta o lote existente (PUT /estoques/{id}).
  /// Recebe os textos digitados e monta o [Estoque] aqui.
  Future<bool> salvarLote({
    int? loteId,
    required int? produtoId,
    required String quantidade,
    required String quantidadeMinima,
    required String localizacao,
    required String notaFiscal,
    required Fornecedor? fornecedor,
  }) => executar(() async {
    if (fornecedor == null) {
      throw const ErroDeValidacao('Selecione o fornecedor.');
    }
    final lote = Estoque(
      id: loteId,
      quantidadeAtual: lerInteiro(quantidade),
      quantidadeMinima: lerInteiro(quantidadeMinima, 'A quantidade mínima'),
      localizacao: localizacao.trim(),
      produtoId: produtoId,
      fornecedorId: fornecedor.id,
      notaFiscal: notaFiscal.trim(),
    );
    if (loteId == null) {
      await _repo.registrarEntrada(lote);
    } else {
      await _repo.atualizar(lote);
    }
    await _recarregarTudo();
  });

  /// DELETE /estoques/{id}: a API recusa se o saldo global ficaria negativo.
  Future<bool> excluirLote(Estoque lote) => executar(() async {
    await _repo.excluir(lote.id!);
    await _recarregarTudo();
  });

  @override
  void dispose() {
    _assinatura.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------------ helpers

  Future<void> _recarregarTudo() async {
    _produtos = List.of(await _produtoRepo.listar());
    _lotes = await _repo.listar();
  }
}
