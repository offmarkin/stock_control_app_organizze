import 'package:flutter/material.dart';

import '../../constants/app_theme.dart';
import 'confirm_dialog.dart';
import 'estado_widgets.dart';

/// Tela de listagem genérica usada pelos CRUDs auxiliares (Clientes,
/// Categorias e Fornecedores): AppBar, lista com pull-to-refresh, toque para
/// editar, deslizar para excluir e botão "+" para cadastrar.
///
/// Ela não conhece ViewModels nem API: recebe os dados e callbacks já prontos.
class CadastroLista<T> extends StatelessWidget {
  const CadastroLista({
    super.key,
    required this.titulo,
    required this.itens,
    required this.isLoading,
    required this.errorMessage,
    required this.onAtualizar,
    required this.onNovo,
    required this.onEditar,
    required this.onExcluir,
    required this.chaveDe,
    required this.tituloDe,
    required this.subtituloDe,
    required this.icone,
    required this.textoVazio,
    this.tooltipNovo = 'Novo cadastro',
  });

  final String titulo;
  final List<T> itens;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onAtualizar;
  final VoidCallback onNovo;
  final void Function(T item) onEditar;
  final Future<void> Function(T item) onExcluir;
  final Object Function(T item) chaveDe;
  final String Function(T item) tituloDe;
  final String Function(T item) subtituloDe;
  final IconData icone;
  final String textoVazio;
  final String tooltipNovo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      floatingActionButton: FloatingActionButton(
        onPressed: onNovo,
        tooltip: tooltipNovo,
        child: const Icon(Icons.add),
      ),
      body: _corpo(context),
    );
  }

  Widget _corpo(BuildContext context) {
    final erro = errorMessage;
    if (isLoading && itens.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (erro != null && itens.isEmpty) {
      return EstadoErro(mensagem: erro, onTentar: () => onAtualizar());
    }
    return RefreshIndicator(
      onRefresh: onAtualizar,
      child: itens.isEmpty
          ? ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          EstadoVazio(
            icone: icone,
            titulo: textoVazio,
            mensagem: 'Toque em "+" para cadastrar.',
          ),
        ],
      )
          : ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        itemCount: itens.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, indice) {
          final item = itens[indice];
          return Dismissible(
            key: ValueKey<Object>(chaveDe(item)),
            direction: DismissDirection.endToStart,
            background: const FundoExcluir(),
            confirmDismiss: (_) => confirmar(
              context,
              titulo: 'Excluir cadastro',
              mensagem:
              'Deseja excluir "${tituloDe(item)}"? Esta ação não pode ser desfeita.',
              textoConfirmar: 'Excluir',
              destrutivo: true,
            ),
            onDismissed: (_) => onExcluir(item),
            child: Card(
              margin: EdgeInsets.zero,
              elevation: 0,
              color: Colors.white,
              shape: AppTheme.cardShape,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: () => onEditar(item),
                leading: CircleAvatar(
                  backgroundColor: AppTheme.sucessoFundo,
                  foregroundColor: AppTheme.verdeEscuro,
                  child: Icon(icone),
                ),
                title: Text(
                  tituloDe(item),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  subtituloDe(item),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          );
        },
      ),
    );
  }
}