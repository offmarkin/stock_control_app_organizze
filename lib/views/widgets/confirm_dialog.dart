import 'package:flutter/material.dart';

import '../../constants/app_theme.dart';

/// Diálogo de confirmação. Devolve true somente se o usuário confirmar.
Future<bool> confirmar(
    BuildContext context, {
      required String titulo,
      required String mensagem,
      String textoConfirmar = 'Confirmar',
      bool destrutivo = false,
    }) async {
  final resultado = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(titulo),
      content: Text(mensagem),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: destrutivo
              ? FilledButton.styleFrom(backgroundColor: AppTheme.perigo)
              : null,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(textoConfirmar),
        ),
      ],
    ),
  );
  return resultado ?? false;
}

/// Fundo vermelho com lixeira exibido ao deslizar um item (`Dismissible`).
class FundoExcluir extends StatelessWidget {
  const FundoExcluir({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: AppTheme.perigo,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(Icons.delete_outline, color: Colors.white),
    );
  }
}