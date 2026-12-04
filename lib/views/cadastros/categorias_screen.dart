import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_theme.dart';
import '../../models/categoria.dart';
import '../../utils/validators.dart';
import '../../viewmodels/categoria_viewmodel.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/cadastro_lista.dart';
import '../widgets/form_sheet.dart';

/// CRUD de categorias: listagem + modal de cadastro/edição.
class CategoriasScreen extends StatefulWidget {
  const CategoriasScreen({super.key});

  @override
  State<CategoriasScreen> createState() => _CategoriasScreenState();
}

class _CategoriasScreenState extends State<CategoriasScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CategoriaViewModel>().carregar();
    });
  }

  void _abrirFormulario([Categoria? categoria]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CategoriaForm(categoria: categoria),
    );
  }

  Future<void> _excluir(Categoria categoria) async {
    final vm = context.read<CategoriaViewModel>();
    final ok = await vm.excluir(categoria);
    if (!mounted) return;
    if (ok) {
      AppSnackBar.sucesso(context, 'Categoria excluída.');
    } else {
      // Ex.: 409 "Não é possível excluir a categoria: possui 4 produtos vinculados."
      AppSnackBar.erro(
          context, vm.errorMessage ?? 'Não foi possível excluir a categoria.');
      vm.limparErro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CategoriaViewModel>();
    return CadastroLista<Categoria>(
      titulo: 'Categorias',
      itens: vm.categorias,
      isLoading: vm.isLoading,
      errorMessage: vm.errorMessage,
      onAtualizar: vm.carregar,
      onNovo: () => _abrirFormulario(),
      onEditar: _abrirFormulario,
      onExcluir: _excluir,
      chaveDe: (c) => c.id ?? c.nome,
      tituloDe: (c) => c.nome,
      subtituloDe: (c) => 'Categoria #${c.id}',
      icone: Icons.category_outlined,
      textoVazio: 'Nenhuma categoria cadastrada',
      tooltipNovo: 'Nova categoria',
    );
  }
}

class _CategoriaForm extends StatefulWidget {
  const _CategoriaForm({this.categoria});

  final Categoria? categoria;

  @override
  State<_CategoriaForm> createState() => _CategoriaFormState();
}

class _CategoriaFormState extends State<_CategoriaForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeCtrl;
  String? _erro;

  bool get _editando => widget.categoria != null;

  @override
  void initState() {
    super.initState();
    _nomeCtrl = TextEditingController(text: widget.categoria?.nome ?? '');
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final vm = context.read<CategoriaViewModel>();
    setState(() => _erro = null);

    final ok = await vm.salvar(
      Categoria(id: widget.categoria?.id, nome: _nomeCtrl.text),
    );
    if (!mounted) return;

    if (ok) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(
              _editando ? 'Categoria atualizada.' : 'Categoria cadastrada.'),
          backgroundColor: AppTheme.sucesso,
          behavior: SnackBarBehavior.floating,
        ));
    } else {
      setState(() => _erro = vm.errorMessage ?? 'Não foi possível salvar.');
      vm.limparErro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final salvando = context.watch<CategoriaViewModel>().isLoading;
    return FormSheet(
      titulo: _editando ? 'Editar categoria' : 'Nova categoria',
      formKey: _formKey,
      salvando: salvando,
      erro: _erro,
      onSalvar: _salvar,
      campos: [
        TextFormField(
          controller: _nomeCtrl,
          textCapitalization: TextCapitalization.sentences,
          decoration: AppTheme.input(
            'Nome da categoria',
            prefixIcon: const Icon(Icons.category_outlined),
          ),
          validator: Validators.nomeCategoria,
        ),
      ],
    );
  }
}