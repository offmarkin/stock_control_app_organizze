import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../constants/app_theme.dart';
import '../../models/cliente.dart';
import '../../models/item_pedido.dart';
import '../../models/produto.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../viewmodels/cliente_viewmodel.dart';
import '../../viewmodels/novo_pedido_viewmodel.dart';
import '../../viewmodels/produto_viewmodel.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/confirm_dialog.dart';
import 'pagamento_sheet.dart';

/// Fluxo de novo pedido:
///  1. escolher o cliente;
///  2. adicionar itens (produto + quantidade) ao carrinho. Cada item vai direto
///     para a API; se faltar estoque, a mensagem da API aparece num SnackBar vermelho;
///  3. finalizar escolhendo a forma de pagamento (PIX, cartão, boleto...).
///
/// Use [NovoPedidoScreen.abrir] para navegar até aqui: ele zera o estado antes.
class NovoPedidoScreen extends StatefulWidget {
  const NovoPedidoScreen({super.key});

  /// Abre a tela com um pedido novo, limpando qualquer estado anterior.
  static Future<void> abrir(BuildContext context) {
    context.read<NovoPedidoViewModel>().iniciar();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NovoPedidoScreen()),
    );
  }

  @override
  State<NovoPedidoScreen> createState() => _NovoPedidoScreenState();
}

class _NovoPedidoScreenState extends State<NovoPedidoScreen> {
  final GlobalKey<FormState> _itemFormKey = GlobalKey<FormState>();
  final TextEditingController _qtdCtrl = TextEditingController(text: '1');
  Produto? _produto;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ClienteViewModel>().carregar();
      context.read<ProdutoViewModel>().carregar();
    });
  }

  @override
  void dispose() {
    _qtdCtrl.dispose();
    super.dispose();
  }

  Future<void> _adicionarItem() async {
    final vm = context.read<NovoPedidoViewModel>();
    if (vm.cliente == null) {
      AppSnackBar.aviso(context, 'Selecione o cliente antes de adicionar itens.');
      return;
    }
    if (!(_itemFormKey.currentState?.validate() ?? false)) return;
    final produto = _produto;
    if (produto == null) return;

    final ok = await vm.adicionarItem(produto, int.parse(_qtdCtrl.text.trim()));
    if (!mounted) return;
    if (ok) {
      setState(() {
        _produto = null;
        _qtdCtrl.text = '1';
      });
    } else {
      // Ex.: "Estoque insuficiente para o produto: Mouse" (vindo da API).
      AppSnackBar.erro(
          context, vm.errorMessage ?? 'Não foi possível adicionar o item.');
      vm.limparErro();
    }
  }

  Future<void> _removerItem(ItemPedido item) async {
    final vm = context.read<NovoPedidoViewModel>();
    final ok = await vm.removerItem(item);
    if (!mounted) return;
    if (!ok) {
      AppSnackBar.erro(
          context, vm.errorMessage ?? 'Não foi possível remover o item.');
      vm.limparErro();
    }
  }

  Future<void> _finalizar() async {
    final vm = context.read<NovoPedidoViewModel>();
    final metodo = await mostrarPagamentoSheet(context, valor: vm.total);
    if (metodo == null || !mounted) return;

    final numero = vm.pedido?.id;
    final ok = await vm.finalizar(metodo);
    if (!mounted) return;
    if (ok) {
      AppSnackBar.sucesso(
          context, 'Pedido #$numero pago com sucesso via ${metodo.label}.');
      Navigator.of(context).pop();
    } else {
      AppSnackBar.erro(
          context, vm.errorMessage ?? 'Não foi possível registrar o pagamento.');
      vm.limparErro();
    }
  }

  Future<void> _manterAberto() async {
    final vm = context.read<NovoPedidoViewModel>();
    final numero = vm.pedido?.id;
    final ok = await vm.manterAberto();
    if (!mounted) return;
    if (ok) {
      AppSnackBar.sucesso(context, 'Pedido #$numero salvo em aberto.');
      Navigator.of(context).pop();
    } else {
      AppSnackBar.erro(
          context, vm.errorMessage ?? 'Não foi possível salvar o pedido.');
      vm.limparErro();
    }
  }

  /// Saída com rascunho em aberto: oferece descartar (devolvendo o estoque).
  Future<void> _confirmarSaida() async {
    final vm = context.read<NovoPedidoViewModel>();
    final descartar = await confirmar(
      context,
      titulo: 'Descartar pedido?',
      mensagem:
      'O pedido ainda não foi pago. Se sair agora, os itens serão removidos e o estoque devolvido.',
      textoConfirmar: 'Descartar',
      destrutivo: true,
    );
    if (!descartar || !mounted) return;

    final ok = await vm.descartar();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      AppSnackBar.erro(
          context, vm.errorMessage ?? 'Não foi possível descartar o pedido.');
      vm.limparErro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NovoPedidoViewModel>();
    final clientes = context.watch<ClienteViewModel>().clientes;
    final produtoVm = context.watch<ProdutoViewModel>();
    final produtos = produtoVm.produtos;

    final clienteSelecionado =
    clientes.contains(vm.cliente) ? vm.cliente : null;
    final produtoSelecionado = produtos.contains(_produto) ? _produto : null;
    final itens = vm.itens;

    return PopScope(
      canPop: !vm.temRascunho,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmarSaida();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(vm.pedidoCriado
              ? 'Pedido #${vm.pedido?.id}'
              : 'Novo pedido'),
        ),
        body: Column(
          children: [
            if (vm.isLoading) const LinearProgressIndicator(minHeight: 3),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // ---------------------------------------------- 1. Cliente
                  const _Titulo(numero: 1, texto: 'Cliente'),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<Cliente>(
                    value: clienteSelecionado,
                    isExpanded: true,
                    decoration: AppTheme.input(
                      'Cliente',
                      prefixIcon: const Icon(Icons.person_outline),
                      helper: clientes.isEmpty
                          ? 'Nenhum cliente cadastrado. Cadastre em Perfil > Gerenciar Clientes.'
                          : (vm.pedidoCriado
                          ? 'Cliente definido para este pedido.'
                          : null),
                    ),
                    hint: const Text('Selecione o cliente'),
                    items: [
                      for (final c in clientes)
                        DropdownMenuItem<Cliente>(
                          value: c,
                          child: Text(
                            '${c.rotulo} · ${c.enderecoCompleto}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: vm.pedidoCriado ? null : vm.selecionarCliente,
                  ),
                  const SizedBox(height: 24),

                  // ------------------------------------------- 2. Itens
                  const _Titulo(numero: 2, texto: 'Adicionar item'),
                  const SizedBox(height: 10),
                  Form(
                    key: _itemFormKey,
                    child: Column(
                      children: [
                        DropdownButtonFormField<Produto>(
                          value: produtoSelecionado,
                          isExpanded: true,
                          decoration: AppTheme.input(
                            'Produto',
                            prefixIcon: const Icon(Icons.inventory_2_outlined),
                          ),
                          hint: const Text('Selecione o produto'),
                          items: [
                            for (final p in produtos)
                              DropdownMenuItem<Produto>(
                                value: p,
                                child: Text(
                                  '${p.nome} · ${Formatters.moeda(p.preco)} · '
                                      '${p.zerado ? 'sem estoque' : '${p.quantidade} un'}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (p) => setState(() => _produto = p),
                          validator: (p) =>
                          p == null ? 'Selecione um produto.' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _qtdCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: AppTheme.input(
                            'Quantidade',
                            prefixIcon: const Icon(Icons.numbers),
                          ),
                          validator: (v) =>
                              Validators.inteiro(v, minimo: 1),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: FilledButton.tonalIcon(
                            onPressed: vm.isLoading ? null : _adicionarItem,
                            icon: const Icon(Icons.add_shopping_cart),
                            label: const Text('Adicionar ao carrinho'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ----------------------------------------- Carrinho
                  Row(
                    children: [
                      const Expanded(
                        child: _Titulo(numero: 3, texto: 'Carrinho'),
                      ),
                      Text(
                        '${itens.length} ${itens.length == 1 ? 'item' : 'itens'}',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (itens.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        'Nenhum item adicionado ainda.',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    )
                  else
                    for (final item in itens) ...[
                      _ItemCarrinho(
                        nome: produtoVm.nomeDoProduto(item.produtoId),
                        item: item,
                        onRemover: vm.isLoading ? null : () => _removerItem(item),
                      ),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.sucessoFundo,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Total do pedido',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Text(
                          Formatters.moeda(vm.total),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                            color: AppTheme.verdeEscuro,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        // -------------------------------------------- 3. Finalizar/pagar
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 52,
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: vm.podeFinalizar ? _finalizar : null,
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(
                        'Finalizar e pagar · ${Formatters.moeda(vm.total)}'),
                  ),
                ),
                if (vm.podeFinalizar) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _manterAberto,
                      icon: const Icon(Icons.schedule),
                      label: const Text('Deixar em aberto (pagar depois)'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Título numerado de cada etapa.
class _Titulo extends StatelessWidget {
  const _Titulo({required this.numero, required this.texto});

  final int numero;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: AppTheme.verdeEscuro,
          child: Text(
            '$numero',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          texto,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

/// Linha do carrinho: produto, quantidade x preço, subtotal e botão remover.
class _ItemCarrinho extends StatelessWidget {
  const _ItemCarrinho({
    required this.nome,
    required this.item,
    required this.onRemover,
  });

  final String nome;
  final ItemPedido item;
  final VoidCallback? onRemover;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      shape: AppTheme.cardShape,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nome,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.quantidade} × ${Formatters.moeda(item.precoUnitario)}',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
            Text(
              Formatters.moeda(item.subtotal),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppTheme.verdeEscuro,
              ),
            ),
            IconButton(
              tooltip: 'Remover item',
              icon: const Icon(Icons.delete_outline, color: AppTheme.perigo),
              onPressed: onRemover,
            ),
          ],
        ),
      ),
    );
  }
}