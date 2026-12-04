import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../constants/app_theme.dart';
import '../../models/fornecedor.dart';
import '../../utils/validators.dart';
import '../../viewmodels/fornecedor_viewmodel.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/cadastro_lista.dart';
import '../widgets/form_sheet.dart';

/// CRUD de fornecedores: listagem + modal de cadastro/edição.
/// A API exige CNPJ (14 dígitos), razão social e contato do vendedor.
class FornecedoresScreen extends StatefulWidget {
  const FornecedoresScreen({super.key});

  @override
  State<FornecedoresScreen> createState() => _FornecedoresScreenState();
}

class _FornecedoresScreenState extends State<FornecedoresScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FornecedorViewModel>().carregar();
    });
  }

  void _abrirFormulario([Fornecedor? fornecedor]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _FornecedorForm(fornecedor: fornecedor),
    );
  }

  Future<void> _excluir(Fornecedor fornecedor) async {
    final vm = context.read<FornecedorViewModel>();
    final ok = await vm.excluir(fornecedor);
    if (!mounted) return;
    if (ok) {
      AppSnackBar.sucesso(context, 'Fornecedor excluído.');
    } else {
      AppSnackBar.erro(
          context, vm.errorMessage ?? 'Não foi possível excluir o fornecedor.');
      vm.limparErro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FornecedorViewModel>();
    return CadastroLista<Fornecedor>(
      titulo: 'Fornecedores',
      itens: vm.fornecedores,
      isLoading: vm.isLoading,
      errorMessage: vm.errorMessage,
      onAtualizar: vm.carregar,
      onNovo: () => _abrirFormulario(),
      onEditar: _abrirFormulario,
      onExcluir: _excluir,
      chaveDe: (f) => f.id ?? f.cnpj,
      tituloDe: (f) => f.razaoSocial,
      subtituloDe: (f) => 'CNPJ ${f.cnpjFormatado}\nContato: ${f.contatoVendedor}',
      icone: Icons.local_shipping_outlined,
      textoVazio: 'Nenhum fornecedor cadastrado',
      tooltipNovo: 'Novo fornecedor',
    );
  }
}

class _FornecedorForm extends StatefulWidget {
  const _FornecedorForm({this.fornecedor});

  final Fornecedor? fornecedor;

  @override
  State<_FornecedorForm> createState() => _FornecedorFormState();
}

class _FornecedorFormState extends State<_FornecedorForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _razaoCtrl;
  late final TextEditingController _cnpjCtrl;
  late final TextEditingController _contatoCtrl;
  String? _erro;

  bool get _editando => widget.fornecedor != null;

  @override
  void initState() {
    super.initState();
    final f = widget.fornecedor;
    _razaoCtrl = TextEditingController(text: f?.razaoSocial ?? '');
    _cnpjCtrl = TextEditingController(text: f?.cnpj ?? '');
    _contatoCtrl = TextEditingController(text: f?.contatoVendedor ?? '');
  }

  @override
  void dispose() {
    _razaoCtrl.dispose();
    _cnpjCtrl.dispose();
    _contatoCtrl.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final vm = context.read<FornecedorViewModel>();
    setState(() => _erro = null);

    final ok = await vm.salvar(Fornecedor(
      id: widget.fornecedor?.id,
      cnpj: _cnpjCtrl.text,
      razaoSocial: _razaoCtrl.text,
      contatoVendedor: _contatoCtrl.text,
    ));
    if (!mounted) return;

    if (ok) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(
              _editando ? 'Fornecedor atualizado.' : 'Fornecedor cadastrado.'),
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
    final salvando = context.watch<FornecedorViewModel>().isLoading;
    return FormSheet(
      titulo: _editando ? 'Editar fornecedor' : 'Novo fornecedor',
      formKey: _formKey,
      salvando: salvando,
      erro: _erro,
      onSalvar: _salvar,
      campos: [
        TextFormField(
          controller: _razaoCtrl,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: AppTheme.input(
            'Nome / Razão social',
            prefixIcon: const Icon(Icons.business_outlined),
          ),
          validator: (v) => Validators.obrigatorio(v, 'A razão social'),
        ),
        TextFormField(
          controller: _cnpjCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(14),
          ],
          textInputAction: TextInputAction.next,
          decoration: AppTheme.input(
            'CNPJ',
            hint: 'Somente números (14 dígitos)',
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
          validator: Validators.cnpj,
        ),
        TextFormField(
          controller: _contatoCtrl,
          textInputAction: TextInputAction.done,
          decoration: AppTheme.input(
            'Contato do vendedor',
            hint: 'Telefone, e-mail ou nome',
            prefixIcon: const Icon(Icons.contact_phone_outlined),
          ),
          validator: (v) => Validators.obrigatorio(v, 'O contato do vendedor'),
        ),
      ],
    );
  }
}