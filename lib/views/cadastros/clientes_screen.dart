import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../constants/app_theme.dart';
import '../../models/cliente.dart';
import '../../utils/validators.dart';
import '../../viewmodels/cliente_viewmodel.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/cadastro_lista.dart';
import '../widgets/form_sheet.dart';

/// CRUD de clientes: listagem + modal de cadastro/edição.
/// A API guarda apenas CPF (11 dígitos) e endereço completo.
class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ClienteViewModel>().carregar();
    });
  }

  void _abrirFormulario([Cliente? cliente]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ClienteForm(cliente: cliente),
    );
  }

  Future<void> _excluir(Cliente cliente) async {
    final vm = context.read<ClienteViewModel>();
    final ok = await vm.excluir(cliente);
    if (!mounted) return;
    if (ok) {
      AppSnackBar.sucesso(context, 'Cliente excluído.');
    } else {
      AppSnackBar.erro(
          context, vm.errorMessage ?? 'Não foi possível excluir o cliente.');
      vm.limparErro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ClienteViewModel>();
    return CadastroLista<Cliente>(
      titulo: 'Clientes',
      itens: vm.clientes,
      isLoading: vm.isLoading,
      errorMessage: vm.errorMessage,
      onAtualizar: vm.carregar,
      onNovo: () => _abrirFormulario(),
      onEditar: _abrirFormulario,
      onExcluir: _excluir,
      chaveDe: (c) => c.id ?? c.cpf,
      tituloDe: (c) => 'CPF ${c.cpfFormatado}',
      subtituloDe: (c) => c.enderecoCompleto,
      icone: Icons.person_outline,
      textoVazio: 'Nenhum cliente cadastrado',
      tooltipNovo: 'Novo cliente',
    );
  }
}

class _ClienteForm extends StatefulWidget {
  const _ClienteForm({this.cliente});

  final Cliente? cliente;

  @override
  State<_ClienteForm> createState() => _ClienteFormState();
}

class _ClienteFormState extends State<_ClienteForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _cpfCtrl;
  late final TextEditingController _enderecoCtrl;
  String? _erro;

  bool get _editando => widget.cliente != null;

  @override
  void initState() {
    super.initState();
    _cpfCtrl = TextEditingController(text: widget.cliente?.cpf ?? '');
    _enderecoCtrl =
        TextEditingController(text: widget.cliente?.enderecoCompleto ?? '');
  }

  @override
  void dispose() {
    _cpfCtrl.dispose();
    _enderecoCtrl.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final vm = context.read<ClienteViewModel>();
    setState(() => _erro = null);

    final ok = await vm.salvar(Cliente(
      id: widget.cliente?.id,
      cpf: _cpfCtrl.text,
      enderecoCompleto: _enderecoCtrl.text,
    ));
    if (!mounted) return;

    if (ok) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(_editando ? 'Cliente atualizado.' : 'Cliente cadastrado.'),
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
    final salvando = context.watch<ClienteViewModel>().isLoading;
    return FormSheet(
      titulo: _editando ? 'Editar cliente' : 'Novo cliente',
      formKey: _formKey,
      salvando: salvando,
      erro: _erro,
      onSalvar: _salvar,
      campos: [
        TextFormField(
          controller: _cpfCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(11),
          ],
          textInputAction: TextInputAction.next,
          decoration: AppTheme.input(
            'CPF',
            hint: 'Somente números (11 dígitos)',
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
          validator: Validators.cpf,
        ),
        TextFormField(
          controller: _enderecoCtrl,
          minLines: 2,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: AppTheme.input(
            'Endereço completo',
            prefixIcon: const Icon(Icons.home_outlined),
          ),
          validator: (v) => Validators.obrigatorio(v, 'O endereço'),
        ),
      ],
    );
  }
}