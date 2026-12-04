import 'package:flutter/material.dart';

import 'estado_widgets.dart';

/// Corpo padrão dos formulários de cadastro abertos em bottom sheet
/// (categorias, clientes e fornecedores).
///
/// Mostra o título, os [campos] dentro de um [Form], a caixa de erro inline
/// (um SnackBar ficaria escondido atrás do modal) e o botão "Salvar", que vira
/// um indicador de progresso enquanto [salvando] for true.
///
/// A tela que usa o `FormSheet` continua dona dos controllers, da validação
/// (`formKey`) e da lógica de salvar (`onSalvar`).
class FormSheet extends StatelessWidget {
  const FormSheet({
    super.key,
    required this.titulo,
    required this.formKey,
    required this.campos,
    required this.onSalvar,
    this.salvando = false,
    this.erro,
    this.rotuloSalvar = 'Salvar',
  });

  final String titulo;
  final GlobalKey<FormState> formKey;
  final List<Widget> campos;
  final VoidCallback onSalvar;
  final bool salvando;

  /// Mensagem de erro exibida acima do botão (null = sem erro).
  final String? erro;

  final String rotuloSalvar;

  @override
  Widget build(BuildContext context) {
    final mensagemErro = erro;

    return Padding(
      // Sobe o formulário junto com o teclado.
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              titulo,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            Form(
              key: formKey,
              child: Column(
                children: [
                  for (var i = 0; i < campos.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    campos[i],
                  ],
                ],
              ),
            ),
            if (mensagemErro != null) ...[
              const SizedBox(height: 12),
              ErroInline(mensagem: mensagemErro),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: salvando ? null : onSalvar,
              child: salvando
                  ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : Text(rotuloSalvar),
            ),
          ],
        ),
      ),
    );
  }
}
