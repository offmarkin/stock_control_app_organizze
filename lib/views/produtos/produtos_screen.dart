import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_theme.dart';
import '../../models/produto.dart';
import '../../utils/formatters.dart';
import '../../viewmodels/produto_viewmodel.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/estado_widgets.dart';
import '../widgets/status_badge.dart';
import 'produto_form_screen.dart';

/// Listagem de produtos: busca por nome, cards, toque para editar, deslizar
/// para excluir e botão flutuante para cadastrar.
/// A View só observa o [ProdutoViewModel] e dispara comandos nele.
class ProdutosScreen extends StatefulWidget {
  const ProdutosScreen({super.key});

  @override
  State<ProdutosScreen> createState() => _ProdutosScreenState();
}

class _ProdutosScreenState extends State<ProdutosScreen> {
  final TextEditingController _buscaCtrl = TextEditingController();

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  void _abrirFormulario([Produto? produto]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProdutoFormScreen(produto: produto),
      ),
    );
  }

  /// Chamado depois que o item foi deslizado (já confirmado no diálogo).
  /// O ViewModel remove o item da lista na hora e desfaz se a API recusar.
  Future<void> _excluir(Produto produto) async {
    final vm = context.read<ProdutoViewModel>();
    final ok = await vm.excluir(produto);
    if (!mounted) return;
    if (ok) {
      AppSnackBar.sucesso(context, '"${produto.nome}" foi excluído.');
    } else {
      AppSnackBar.erro(
          context, vm.errorMessage ?? 'Não foi possível excluir o produto.');
      vm.limparErro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProdutoViewModel>();
    final lista = vm.produtosFiltrados;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produtos'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: vm.isLoading ? null : () => vm.carregar(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _abrirFormulario(),
        tooltip: 'Novo produto',
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _buscaCtrl,
              onChanged: vm.buscar,
              textInputAction: TextInputAction.search,
              decoration: AppTheme.input(
                'Buscar produto por nome',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _buscaCtrl.text.isEmpty
                    ? null
                    : IconButton(
                  tooltip: 'Limpar busca',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _buscaCtrl.clear();
                    vm.buscar('');
                  },
                ),
              ),
            ),
          ),
          Expanded(child: _corpo(vm, lista)),
        ],
      ),
    );
  }

  Widget _corpo(ProdutoViewModel vm, List<Produto> lista) {
    final erro = vm.errorMessage;
    if (vm.isLoading && vm.produtos.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (erro != null && vm.produtos.isEmpty) {
      return EstadoErro(mensagem: erro, onTentar: () => vm.carregar());
    }
    return RefreshIndicator(
      onRefresh: () => vm.carregar(),
      child: lista.isEmpty
          ? ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          EstadoVazio(
            icone: Icons.inventory_2_outlined,
            titulo: vm.busca.isEmpty
                ? 'Nenhum produto cadastrado'
                : 'Nenhum produto encontrado',
            mensagem: vm.busca.isEmpty
                ? 'Toque em "+" para cadastrar o primeiro.'
                : 'Tente buscar por outro nome.',
          ),
        ],
      )
          : ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        itemCount: lista.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, indice) {
          final produto = lista[indice];
          return Dismissible(
            key: ValueKey<String>('produto-${produto.id}'),
            direction: DismissDirection.endToStart,
            background: const FundoExcluir(),
            confirmDismiss: (_) => confirmar(
              context,
              titulo: 'Excluir produto',
              mensagem:
              'Deseja excluir "${produto.nome}"? Esta ação não pode ser desfeita.',
              textoConfirmar: 'Excluir',
              destrutivo: true,
            ),
            onDismissed: (_) => _excluir(produto),
            child: _ProdutoCard(
              produto: produto,
              onTap: () => _abrirFormulario(produto),
            ),
          );
        },
      ),
    );
  }
}

/// Card limpo de um produto: nome, categoria, preço em Real e saldo.
class _ProdutoCard extends StatelessWidget {
  const _ProdutoCard({required this.produto, required this.onTap});

  final Produto produto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sku = produto.sku;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      shape: AppTheme.cardShape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppTheme.sucessoFundo,
                foregroundColor: AppTheme.verdeEscuro,
                child: Icon(Icons.inventory_2_outlined),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      produto.nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      produto.categoria?.nome ?? 'Sem categoria',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    if (sku != null && sku.isNotEmpty)
                      Text(
                        'SKU $sku',
                        style: TextStyle(
                            color: Colors.grey.shade600, fontSize: 12),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Formatters.moeda(produto.preco),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppTheme.verdeEscuro,
                    ),
                  ),
                  const SizedBox(height: 6),
                  EstoqueBadge(quantidade: produto.quantidade),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}