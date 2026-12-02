import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_theme.dart';
import '../../models/produto.dart';
import '../../viewmodels/estoque_viewmodel.dart';
import '../../viewmodels/produto_viewmodel.dart';
import '../widgets/estado_widgets.dart';
import '../widgets/status_badge.dart';
import 'estoque_sheet.dart';

/// Visão de saldo: todos os produtos com a quantidade em estoque.
/// Itens zerados (badge vermelha) ou com menos de [kEstoqueBaixoLimite]
/// unidades (badge laranja) aparecem primeiro. Tocar abre o modal de
/// entrada/ajuste de estoque.
class EstoqueScreen extends StatefulWidget {
  const EstoqueScreen({super.key});

  @override
  State<EstoqueScreen> createState() => _EstoqueScreenState();
}

class _EstoqueScreenState extends State<EstoqueScreen> {
  bool _somenteAlertas = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<EstoqueViewModel>().carregar();
    });
  }

  void _abrirModal(Produto produto) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => EstoqueSheet(produto: produto),
    );
  }

  @override
  Widget build(BuildContext context) {
    final produtoVm = context.watch<ProdutoViewModel>();
    final estoqueVm = context.watch<EstoqueViewModel>();

    // Menor saldo primeiro: os itens críticos ficam no topo.
    final lista = [...produtoVm.produtos]
      ..sort((a, b) => a.quantidade.compareTo(b.quantidade));
    final visiveis =
    _somenteAlertas ? lista.where((p) => p.emAlerta).toList() : lista;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Estoque'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: estoqueVm.isLoading ? null : () => estoqueVm.carregar(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: _ResumoAlerta(
                    titulo: 'Zerados',
                    valor: produtoVm.totalZerados,
                    cor: AppTheme.perigo,
                    fundo: AppTheme.perigoFundo,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ResumoAlerta(
                    titulo: 'Baixo (< $kEstoqueBaixoLimite)',
                    valor: produtoVm.totalEstoqueBaixo,
                    cor: AppTheme.alerta,
                    fundo: AppTheme.alertaFundo,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('Somente alertas'),
                selected: _somenteAlertas,
                onSelected: (v) => setState(() => _somenteAlertas = v),
              ),
            ),
          ),
          Expanded(child: _corpo(produtoVm, estoqueVm, visiveis)),
        ],
      ),
    );
  }

  Widget _corpo(
      ProdutoViewModel produtoVm,
      EstoqueViewModel estoqueVm,
      List<Produto> visiveis,
      ) {
    final erro = estoqueVm.errorMessage ?? produtoVm.errorMessage;
    if ((estoqueVm.isLoading || produtoVm.isLoading) &&
        produtoVm.produtos.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (erro != null && produtoVm.produtos.isEmpty) {
      return EstadoErro(mensagem: erro, onTentar: () => estoqueVm.carregar());
    }
    return RefreshIndicator(
      onRefresh: () => estoqueVm.carregar(),
      child: visiveis.isEmpty
          ? ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 60),
          EstadoVazio(
            icone: Icons.warehouse_outlined,
            titulo: _somenteAlertas
                ? 'Nenhum item em alerta'
                : 'Nenhum produto cadastrado',
            mensagem: _somenteAlertas
                ? 'Todos os produtos estão com estoque saudável.'
                : 'Cadastre produtos na aba Produtos.',
          ),
        ],
      )
          : ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: visiveis.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, indice) {
          final produto = visiveis[indice];
          return Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: Colors.white,
            shape: AppTheme.cardShape,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () => _abrirModal(produto),
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              title: Text(
                produto.nome,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(produto.categoria?.nome ?? 'Sem categoria'),
              trailing: EstoqueBadge(quantidade: produto.quantidade),
            ),
          );
        },
      ),
    );
  }
}

/// Mini-card de contagem de alertas.
class _ResumoAlerta extends StatelessWidget {
  const _ResumoAlerta({
    required this.titulo,
    required this.valor,
    required this.cor,
    required this.fundo,
  });

  final String titulo;
  final int valor;
  final Color cor;
  final Color fundo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Text(
            '$valor',
            style: TextStyle(
              color: cor,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              titulo,
              style: TextStyle(color: cor, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}