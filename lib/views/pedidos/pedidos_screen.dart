import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_theme.dart';
import '../../models/pedido.dart';
import '../../utils/formatters.dart';
import '../../viewmodels/pedido_viewmodel.dart';
import '../widgets/estado_widgets.dart';
import '../widgets/status_badge.dart';
import 'novo_pedido_screen.dart';
import 'pedido_detalhe_sheet.dart';
import '../extensions/model_apresentacao.dart';

/// Listagem de pedidos: ID, cliente, valor total, data e badge colorida de status.
class PedidosScreen extends StatefulWidget {
  const PedidosScreen({super.key});

  @override
  State<PedidosScreen> createState() => _PedidosScreenState();
}

class _PedidosScreenState extends State<PedidosScreen> {
  void _abrirDetalhe(Pedido pedido) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => PedidoDetalheSheet(pedido: pedido),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PedidoViewModel>();
    final pedidos = vm.pedidos;
    final erro = vm.errorMessage;

    Widget corpo;
    if (vm.isLoading && pedidos.isEmpty) {
      corpo = const Center(child: CircularProgressIndicator());
    } else if (erro != null && pedidos.isEmpty) {
      corpo = EstadoErro(mensagem: erro, onTentar: () => vm.carregar());
    } else {
      corpo = RefreshIndicator(
        onRefresh: () => vm.carregar(),
        child: pedidos.isEmpty
            ? ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 80),
            EstadoVazio(
              icone: Icons.receipt_long_outlined,
              titulo: 'Nenhum pedido ainda',
              mensagem: 'Toque em "Novo pedido" para criar o primeiro.',
            ),
          ],
        )
            : ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          itemCount: pedidos.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, indice) {
            final pedido = pedidos[indice];
            return _PedidoCard(
              pedido: pedido,
              onTap: () => _abrirDetalhe(pedido),
            );
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pedidos'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: vm.isLoading ? null : () => vm.carregar(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => NovoPedidoScreen.abrir(context),
        icon: const Icon(Icons.add),
        label: const Text('Novo pedido'),
      ),
      body: corpo,
    );
  }
}

/// Card de um pedido na listagem.
class _PedidoCard extends StatelessWidget {
  const _PedidoCard({required this.pedido, required this.onTap});

  final Pedido pedido;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cliente = pedido.cliente;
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pedido #${pedido.id}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      cliente == null ? 'Cliente não informado' : cliente.rotulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey.shade800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Formatters.data(pedido.dataPedido),
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusPedidoBadge(status: pedido.status),
                  const SizedBox(height: 8),
                  Text(
                    Formatters.moeda(pedido.valorTotal),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppTheme.verdeEscuro,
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