import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_theme.dart';
import '../../models/pedido.dart';
import '../../utils/formatters.dart';
import '../../viewmodels/pedido_viewmodel.dart';
import '../../viewmodels/produto_viewmodel.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/estado_widgets.dart';
import '../widgets/status_badge.dart';
import 'pagamento_sheet.dart';

/// Detalhes de um pedido (itens, total, status) com as ações possíveis:
/// pedidos ABERTO podem ser pagos ou cancelados.
class PedidoDetalheSheet extends StatefulWidget {
  const PedidoDetalheSheet({super.key, required this.pedido});

  final Pedido pedido;

  @override
  State<PedidoDetalheSheet> createState() => _PedidoDetalheSheetState();
}

class _PedidoDetalheSheetState extends State<PedidoDetalheSheet> {
  String? _erro;

  /// Fecha o modal e mostra a confirmação na tela de baixo.
  void _fecharComSucesso(String mensagem) {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(mensagem),
        backgroundColor: AppTheme.sucesso,
        behavior: SnackBarBehavior.floating,
      ));
  }

  Future<void> _cancelar(Pedido pedido) async {
    final confirmado = await confirmar(
      context,
      titulo: 'Cancelar pedido',
      mensagem: 'Deseja cancelar o pedido #${pedido.id}?',
      textoConfirmar: 'Cancelar pedido',
      destrutivo: true,
    );
    if (!confirmado || !mounted) return;

    final vm = context.read<PedidoViewModel>();
    setState(() => _erro = null);
    final ok = await vm.cancelar(pedido);
    if (!mounted) return;
    if (ok) {
      _fecharComSucesso('Pedido #${pedido.id} cancelado.');
    } else {
      setState(() => _erro = vm.errorMessage ?? 'Não foi possível cancelar.');
      vm.limparErro();
    }
  }

  Future<void> _pagar(Pedido pedido) async {
    final metodo = await mostrarPagamentoSheet(context, valor: pedido.valorTotal);
    if (metodo == null || !mounted) return;

    final vm = context.read<PedidoViewModel>();
    setState(() => _erro = null);
    final ok = await vm.pagar(pedido, metodo);
    if (!mounted) return;
    if (ok) {
      _fecharComSucesso('Pedido #${pedido.id} pago via ${metodo.label}.');
    } else {
      setState(() => _erro = vm.errorMessage ?? 'Não foi possível pagar.');
      vm.limparErro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pedidoVm = context.watch<PedidoViewModel>();
    final produtoVm = context.watch<ProdutoViewModel>();

    // Usa a versão mais recente do pedido (a lista é recarregada nas ações).
    final pedido = pedidoVm.pedidos.firstWhere(
          (p) => p.id == widget.pedido.id,
      orElse: () => widget.pedido,
    );
    final processando = pedidoVm.isLoading;
    final erro = _erro;
    final cliente = pedido.cliente;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pedido #${pedido.id}',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              StatusPedidoBadge(status: pedido.status),
            ],
          ),
          const SizedBox(height: 8),
          Text('Data: ${Formatters.data(pedido.dataPedido)}'),
          if (cliente != null) ...[
            const SizedBox(height: 2),
            Text('Cliente: ${cliente.rotulo}'),
            Text(
              cliente.enderecoCompleto,
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ],
          const Divider(height: 28),
          Text('Itens', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          if (pedido.itens.isEmpty)
            Text('Este pedido não tem itens.',
                style: TextStyle(color: Colors.grey.shade600))
          else
            for (final item in pedido.itens)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.quantidade} × ${produtoVm.nomeDoProduto(item.produtoId)}',
                      ),
                    ),
                    Text(
                      Formatters.moeda(item.subtotal),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
          const Divider(height: 28),
          Row(
            children: [
              const Expanded(
                child: Text('Total',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              Text(
                Formatters.moeda(pedido.valorTotal),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.verdeEscuro,
                ),
              ),
            ],
          ),
          if (erro != null) ...[
            const SizedBox(height: 14),
            ErroInline(mensagem: erro),
          ],
          if (pedido.aberto) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: processando ? null : () => _cancelar(pedido),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.perigo,
                    ),
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: processando || pedido.valorTotal <= 0
                        ? null
                        : () => _pagar(pedido),
                    icon: const Icon(Icons.payments_outlined),
                    label: const Text('Pagar'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}