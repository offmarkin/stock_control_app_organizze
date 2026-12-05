import 'dart:collection';

import '../models/cliente.dart';
import '../models/enums.dart';
import '../models/item_pedido.dart';
import '../models/pedido.dart';
import '../models/produto.dart';
import '../repositories/api_exception.dart';
import '../repositories/item_pedido_repository.dart';
import '../repositories/pedido_repository.dart';
import '../repositories/produto_repository.dart';
import '../usecases/pagar_pedido_use_case.dart';
import 'base_viewmodel.dart';
import 'erro_de_validacao.dart';

/// Estado do fluxo "Novo pedido".
///
/// Como a API baixa o estoque no momento em que o item é adicionado, o
/// "carrinho" desta tela É o próprio pedido ABERTO no servidor:
///  1. Ao adicionar o 1º item, o pedido é criado (POST /pedidos).
///  2. Cada item vai para a API (POST /itens-pedido). Se não houver saldo, a API
///     responde 400 "Estoque insuficiente..." e a mensagem vai para `errorMessage`.
///  3. Depois de cada mudança o pedido é relido (GET /pedidos/{id}); assim
///     itens, subtotais e total mostrados são sempre os do servidor.
///  4. Finalizar = POST /pagamentos (o pedido passa para PAGO), pelo
///     [PagarPedidoUseCase].
///  5. Sair sem finalizar = descartar: remove os itens (devolvendo o estoque) e
///     exclui o pedido em rascunho.
///
/// Este ViewModel não conhece os outros: para atualizar saldos e a lista de
/// pedidos ele pede aos repositórios, que avisam quem observa.
class NovoPedidoViewModel extends BaseViewModel {
  NovoPedidoViewModel(
    this._pedidoRepo,
    this._itemRepo,
    this._produtoRepo,
    this._pagarPedido,
  );

  final PedidoRepository _pedidoRepo;
  final ItemPedidoRepository _itemRepo;
  final ProdutoRepository _produtoRepo;
  final PagarPedidoUseCase _pagarPedido;

  Cliente? _cliente;
  Produto? _produtoSelecionado;
  Pedido? _pedido;
  bool _finalizado = false;

  // ---------------------------------------------------------------- leitura

  Cliente? get cliente => _cliente;

  /// Produto escolhido no formulário "Adicionar item" (antes de ir ao carrinho).
  Produto? get produtoSelecionado => _produtoSelecionado;
  Pedido? get pedido => _pedido;

  /// true depois que o pedido já foi criado na API (cliente fica travado).
  bool get pedidoCriado => _pedido?.id != null;

  /// Itens do carrinho (vindos do servidor).
  UnmodifiableListView<ItemPedido> get itens =>
      UnmodifiableListView(_pedido?.itens ?? const <ItemPedido>[]);

  /// Total calculado pelo servidor.
  double get total => _pedido?.valorTotal ?? 0;

  /// Existe um pedido criado que ainda não foi pago nem descartado.
  bool get temRascunho => pedidoCriado && !_finalizado;

  bool get podeFinalizar =>
      (_pedido?.podeSerPago ?? false) && itens.isNotEmpty && !isLoading;

  // ------------------------------------------------------- validação (View)

  /// Quantidade do item: inteiro de pelo menos 1.
  String? validarQuantidade(String? valor) => inteiroMinimo(valor, minimo: 1);

  String? validarProduto(Produto? produto) =>
      produto == null ? 'Selecione um produto.' : null;

  // ----------------------------------------------------------------- comandos

  /// Zera o estado. Chamado quando a tela abre.
  void iniciar() {
    _cliente = null;
    _produtoSelecionado = null;
    _pedido = null;
    _finalizado = false;
    limparErro();
    notifyListeners();
  }

  void selecionarCliente(Cliente? cliente) {
    if (pedidoCriado) return; // depois de criado, o cliente não muda
    _cliente = cliente;
    notifyListeners();
  }

  void selecionarProduto(Produto? produto) {
    _produtoSelecionado = produto;
    notifyListeners();
  }

  /// Adiciona o item ao pedido: [quantidade] unidades do [produtoSelecionado].
  /// Recebe o texto digitado e o converte aqui. Retorna false (e preenche
  /// `errorMessage`) se faltar cliente ou produto, se a quantidade não for um
  /// número ou se a API recusar, por exemplo por estoque insuficiente. Em caso
  /// de sucesso a seleção de produto é limpa para o próximo item.
  Future<bool> adicionarItem(String quantidade) => executar(() async {
    final clienteId = _cliente?.id;
    final produtoId = _produtoSelecionado?.id;
    if (clienteId == null) {
      throw const ErroDeValidacao(
        'Selecione o cliente antes de adicionar itens.',
      );
    }
    if (produtoId == null) {
      throw const ErroDeValidacao('Selecione um produto.');
    }
    final unidades = lerInteiro(quantidade);

    // Cria o pedido (ABERTO, total 0) na primeira vez.
    _pedido ??=
        await _pedidoRepo.criar(clienteId: clienteId, data: DateTime.now());

    await _itemRepo.adicionar(
      ItemPedido(
        quantidade: unidades,
        pedidoId: _pedido!.id!,
        produtoId: produtoId,
      ),
    );
    await _sincronizar();
    _produtoSelecionado = null;
  });

  /// Remove um item (a API devolve a quantidade ao estoque).
  Future<bool> removerItem(ItemPedido item) => executar(() async {
    final id = item.id;
    if (id == null) return;
    await _itemRepo.remover(id);
    await _sincronizar();
  });

  /// Registra o pagamento. Em caso de sucesso o pedido fica PAGO.
  Future<bool> finalizar(MetodoPagamento metodo) => executar(() async {
    final id = _pedido?.id;
    if (id == null) {
      throw const ErroDeValidacao('Adicione ao menos um item ao pedido.');
    }
    await _pagarPedido(id, metodo);
    _finalizado = true;
  });

  /// Mantém o pedido ABERTO (aguardando pagamento) no servidor, sem pagar nem
  /// descartar. Ele aparece na lista de Pedidos e pode ser pago ou cancelado depois.
  Future<bool> manterAberto() => executar(() async {
    if (_pedido?.id == null) return;
    await _atualizarPedidos();
    _finalizado = true; // deixa de ser rascunho: sair não pede para descartar
  });

  /// Descarta o rascunho: devolve o estoque dos itens e apaga o pedido.
  Future<bool> descartar() => executar(() async {
    final atual = _pedido;
    final id = atual?.id;
    if (atual == null || id == null) {
      _cliente = null;
      _pedido = null;
      return;
    }
    for (final item in List<ItemPedido>.from(atual.itens)) {
      final itemId = item.id;
      if (itemId != null) await _itemRepo.remover(itemId);
    }
    await _pedidoRepo.excluir(id);
    _cliente = null;
    _pedido = null;
    await _atualizarSaldos();
    await _atualizarPedidos();
  });

  // ------------------------------------------------------------------ helpers

  /// Relê o pedido (itens + total) e os saldos de estoque.
  Future<void> _sincronizar() async {
    final id = _pedido!.id!;
    _pedido = await _pedidoRepo.buscarPorId(id);
    await _atualizarSaldos();
  }

  /// Pede ao repositório para recarregar os produtos; quem observa a lista
  /// (ProdutoViewModel, EstoqueViewModel) é avisado pelo repositório. Se a
  /// recarga falhar, o saldo só se atualiza na próxima carga: isso não deve
  /// desfazer a ação principal, que já deu certo.
  Future<void> _atualizarSaldos() async {
    try {
      await _produtoRepo.listar();
    } on ApiException {
      // best-effort
    }
  }

  /// Mesma ideia de [_atualizarSaldos], para a lista de pedidos.
  Future<void> _atualizarPedidos() async {
    try {
      await _pedidoRepo.listar();
    } on ApiException {
      // best-effort
    }
  }
}
