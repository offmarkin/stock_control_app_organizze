import 'package:flutter/material.dart';

import '../../constants/app_theme.dart';

/// SnackBars padronizados. Erros da API (ex.: "Estoque insuficiente...") usam
/// o vermelho, conforme o requisito.
class AppSnackBar {
  AppSnackBar._();

  static void erro(BuildContext context, String mensagem) => _mostrar(
    context,
    mensagem,
    Colors.red.shade700,
    Icons.error_outline,
    const Duration(seconds: 5),
  );

  static void sucesso(BuildContext context, String mensagem) => _mostrar(
    context,
    mensagem,
    AppTheme.sucesso,
    Icons.check_circle_outline,
    const Duration(seconds: 3),
  );

  static void aviso(BuildContext context, String mensagem) => _mostrar(
    context,
    mensagem,
    AppTheme.alerta,
    Icons.info_outline,
    const Duration(seconds: 4),
  );

  static void _mostrar(
      BuildContext context,
      String mensagem,
      Color cor,
      IconData icone,
      Duration duracao,
      ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: cor,
          behavior: SnackBarBehavior.floating,
          duration: duracao,
          content: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icone, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  mensagem,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
  }
}