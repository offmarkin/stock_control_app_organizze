import 'package:flutter/material.dart';

import '../../constants/app_theme.dart';
import '../../models/enums.dart';
import '../../utils/formatters.dart';
import '../extensions/model_apresentacao.dart';

/// Abre o modal de escolha da forma de pagamento.
/// Devolve o [MetodoPagamento] escolhido, ou null se o usuário fechar o modal.
Future<MetodoPagamento?> mostrarPagamentoSheet(
    BuildContext context, {
      required double valor,
    }) {
  return showModalBottomSheet<MetodoPagamento>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _PagamentoSheet(valor: valor),
  );
}

IconData _iconeDoMetodo(MetodoPagamento metodo) {
  switch (metodo) {
    case MetodoPagamento.pix:
      return Icons.pix;
    case MetodoPagamento.cartaoCredito:
      return Icons.credit_card;
    case MetodoPagamento.cartaoDebito:
      return Icons.payment;
    case MetodoPagamento.boleto:
      return Icons.receipt_long_outlined;
  }
}

class _PagamentoSheet extends StatefulWidget {
  const _PagamentoSheet({required this.valor});

  final double valor;

  @override
  State<_PagamentoSheet> createState() => _PagamentoSheetState();
}

class _PagamentoSheetState extends State<_PagamentoSheet> {
  MetodoPagamento? _selecionado;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Forma de pagamento',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Total a pagar: ${Formatters.moeda(widget.valor)}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.verdeEscuro,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 14),
          for (final metodo in MetodoPagamento.values) ...[
            _OpcaoPagamento(
              metodo: metodo,
              selecionado: _selecionado == metodo,
              onTap: () => setState(() => _selecionado = metodo),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              onPressed: _selecionado == null
                  ? null
                  : () => Navigator.of(context).pop(_selecionado),
              icon: const Icon(Icons.check),
              label: const Text('Confirmar pagamento'),
            ),
          ),
        ],
      ),
    );
  }
}

class _OpcaoPagamento extends StatelessWidget {
  const _OpcaoPagamento({
    required this.metodo,
    required this.selecionado,
    required this.onTap,
  });

  final MetodoPagamento metodo;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionado ? AppTheme.sucessoFundo : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selecionado ? AppTheme.verdeMedio : const Color(0xFFCBD5E1),
          width: selecionado ? 2 : 1,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(_iconeDoMetodo(metodo), color: AppTheme.verdeEscuro),
        title: Text(
          metodo.label,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        trailing: Icon(
          selecionado ? Icons.check_circle : Icons.radio_button_unchecked,
          color: selecionado ? AppTheme.verdeEscuro : Colors.grey,
        ),
      ),
    );
  }
}