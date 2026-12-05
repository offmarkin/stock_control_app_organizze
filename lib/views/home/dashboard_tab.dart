import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_theme.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/pedido_viewmodel.dart';
import '../../viewmodels/produto_viewmodel.dart';
import '../pedidos/novo_pedido_screen.dart';
import '../produtos/produto_form_screen.dart';

/// Aba "Início": contadores que se atualizam sozinhos.
///
/// Os números vêm de `context.watch` nos ViewModels de produtos e pedidos:
/// cadastrar/excluir um produto, ajustar o estoque ou fechar um pedido em
/// qualquer outra tela muda estes contadores automaticamente.
class DashboardTab extends StatelessWidget {
  const DashboardTab({
    super.key,
    required this.onAtualizar,
    required this.onIrPara,
  });

  /// Recarrega todos os dados (pull-to-refresh e botão "Tentar de novo").
  final Future<void> Function() onAtualizar;

  /// Troca a aba do `NavigationBar` (índice).
  final ValueChanged<int> onIrPara;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final produtoVm = context.watch<ProdutoViewModel>();
    final pedidoVm = context.watch<PedidoViewModel>();
    final erro = produtoVm.errorMessage ?? pedidoVm.errorMessage;

    return Scaffold(
      appBar: AppBar(title: const Text('Organizze - Controle de Estoque e Pedidos')),
      body: RefreshIndicator(
        onRefresh: onAtualizar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [



            // Logo do Organizze
           
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Image.asset(
                  'assets/logo_fundo_transparente.png',
                  width: 190,
                  fit: BoxFit.contain,
                  alignment: Alignment.centerLeft,
                ),
              ),
            ),



            Text(
              'Olá, ${auth.nomeUsuario}!',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Resumo da operação',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 16),
            if (erro != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.perigoFundo,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off_outlined,
                        color: AppTheme.perigo),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        erro,
                        style: const TextStyle(color: Color(0xFF991B1B)),
                      ),
                    ),
                    TextButton(
                      onPressed: () => onAtualizar(),
                      child: const Text('Tentar de novo'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.3,
              children: [
                _ResumoCard(
                  icone: Icons.inventory_2_outlined,
                  titulo: 'Produtos',
                  valor: produtoVm.totalProdutos,
                  cor: AppTheme.verdeEscuro,
                  fundo: AppTheme.sucessoFundo,
                  onTap: () => onIrPara(1),
                ),
                _ResumoCard(
                  icone: Icons.warning_amber_rounded,
                  titulo: 'Estoque em alerta',
                  valor: produtoVm.totalEmAlerta,
                  cor: AppTheme.alerta,
                  fundo: AppTheme.alertaFundo,
                  onTap: () => onIrPara(2),
                ),
                _ResumoCard(
                  icone: Icons.receipt_long_outlined,
                  titulo: 'Pedidos',
                  valor: pedidoVm.totalPedidos,
                  cor: const Color(0xFF7C3AED),
                  fundo: const Color(0xFFEDE9FE),
                  onTap: () => onIrPara(3),
                ),
                _ResumoCard(
                  icone: Icons.schedule,
                  titulo: 'Pedidos em aberto',
                  valor: pedidoVm.totalAbertos,
                  cor: const Color(0xFF1D4ED8),
                  fundo: const Color(0xFFDBEAFE),
                  onTap: () => onIrPara(3),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Ações rápidas',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => NovoPedidoScreen.abrir(context),
                    icon: const Icon(Icons.add_shopping_cart),
                    label: const Text('Novo pedido'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ProdutoFormScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Novo produto'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


class _ResumoCard extends StatelessWidget {
  const _ResumoCard({
    required this.icone,
    required this.titulo,
    required this.valor,
    required this.cor,
    required this.fundo,
    required this.onTap,
  });

  final IconData icone;
  final String titulo;
  final int valor;
  final Color cor;
  final Color fundo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: fundo,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: onTap,

        child: Padding(
          padding: const EdgeInsets.all(14),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [

              // Ícone e seta de navegação
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 38,
                    height: 38,

                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(10),
                    ),

                    child: Icon(
                      icone,
                      color: cor,
                      size: 23,
                    ),
                  ),

                  Icon(
                    Icons.chevron_right_rounded,
                    color: cor,
                    size: 20,
                  ),
                ],
              ),

              // Quantidade e título
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    '$valor',
                    style: TextStyle(
                      color: cor,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,

                    style: TextStyle(
                      color: cor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
