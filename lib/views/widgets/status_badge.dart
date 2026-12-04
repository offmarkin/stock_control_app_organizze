import 'package:flutter/material.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_theme.dart';
import '../../models/enums.dart';

/// Pílula colorida base das badges.
class _Pilula extends StatelessWidget {
  const _Pilula({
    required this.texto,
    required this.fundo,
    required this.cor,
    this.icone,
  });

  final String texto;
  final Color fundo;
  final Color cor;
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 14, color: cor),
            const SizedBox(width: 4),
          ],
          Text(
            texto,
            style: TextStyle(
              color: cor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge do status do pedido: ABERTO (azul), PAGO (verde), CANCELADO (vermelha).
class StatusPedidoBadge extends StatelessWidget {
  const StatusPedidoBadge({super.key, required this.status});

  final StatusPedido status;

  @override
  Widget build(BuildContext context) {
    Color fundo;
    Color cor;
    IconData icone;
    switch (status) {
      case StatusPedido.aberto:
        fundo = const Color(0xFFDBEAFE);
        cor = const Color(0xFF1D4ED8);
        icone = Icons.schedule;
        break;
      case StatusPedido.pago:
        fundo = AppTheme.sucessoFundo;
        cor = AppTheme.sucesso;
        icone = Icons.check_circle_outline;
        break;
      case StatusPedido.cancelado:
        fundo = AppTheme.perigoFundo;
        cor = AppTheme.perigo;
        icone = Icons.cancel_outlined;
        break;
      case StatusPedido.desconhecido:
        fundo = AppTheme.neutroFundo;
        cor = AppTheme.neutro;
        icone = Icons.help_outline;
        break;
    }
    return _Pilula(
      texto: status.label.toUpperCase(),
      fundo: fundo,
      cor: cor,
      icone: icone,
    );
  }
}

/// Badge de saldo de estoque:
///  - vermelha: zerado
///  - laranja: baixo (menos de [kEstoqueBaixoLimite] unidades)
///  - verde: normal
class EstoqueBadge extends StatelessWidget {
  const EstoqueBadge({super.key, required this.quantidade});

  final int quantidade;

  @override
  Widget build(BuildContext context) {
    if (quantidade <= 0) {
      return const _Pilula(
        texto: 'Zerado',
        fundo: AppTheme.perigoFundo,
        cor: AppTheme.perigo,
        icone: Icons.error_outline,
      );
    }
    if (quantidade < kEstoqueBaixoLimite) {
      return _Pilula(
        texto: 'Baixo · $quantidade un',
        fundo: AppTheme.alertaFundo,
        cor: AppTheme.alerta,
        icone: Icons.warning_amber_rounded,
      );
    }
    return _Pilula(
      texto: '$quantidade un',
      fundo: AppTheme.sucessoFundo,
      cor: AppTheme.sucesso,
    );
  }
}