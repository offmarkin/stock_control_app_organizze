import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_theme.dart';
import '../../models/estoque.dart';
import '../../models/fornecedor.dart';
import '../../models/produto.dart';
import '../../utils/validators.dart';
import '../../viewmodels/estoque_viewmodel.dart';
import '../../viewmodels/fornecedor_viewmodel.dart';
import '../../viewmodels/produto_viewmodel.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/estado_widgets.dart';
import '../widgets/status_badge.dart';

/// Modal (bottom sheet) de entrada/ajuste de estoque de um produto.
///
/// - "Registrar entrada" -> POST /estoques (soma ao saldo do produto).
/// - Tocar no lápis de um lote -> PUT /estoques/{id} (ajusta o lote).
/// - Lixeira -> DELETE /estoques/{id} (a API recusa se o saldo ficar negativo).
///
/// A API exige fornecedor e nota fiscal em toda entrada. Erros da API aparecem
/// numa caixa vermelha dentro do próprio modal.
class EstoqueSheet extends StatefulWidget {
  const EstoqueSheet({super.key, required this.produto});

  final Produto produto;

  @override
  State<EstoqueSheet> createState() => _EstoqueSheetState();
}

class _EstoqueSheetState extends State<EstoqueSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _qtdCtrl = TextEditingController();
  final TextEditingController _minCtrl =
  TextEditingController(text: '$kEstoqueBaixoLimite');
  final TextEditingController _localCtrl = TextEditingController();
  final TextEditingController _nfCtrl = TextEditingController();

  Fornecedor? _fornecedor;
  Estoque? _editando; // lote em ajuste (null = nova entrada)
  String? _erro;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FornecedorViewModel>().carregar();
    });
  }

  @override
  void dispose() {
    _qtdCtrl.dispose();
    _minCtrl.dispose();
    _localCtrl.dispose();
    _nfCtrl.dispose();
    super.dispose();
  }

  void _iniciarEdicao(Estoque lote) {
    setState(() {
      _editando = lote;
      _erro = null;
      _qtdCtrl.text = '${lote.quantidadeAtual}';
      _minCtrl.text = '${lote.quantidadeMinima}';
      _localCtrl.text = lote.localizacao;
      _nfCtrl.clear(); // a API não devolve a nota fiscal do lote
      _fornecedor = null; // nem o fornecedor
    });
  }

  void _cancelarEdicao() {
    setState(() {
      _editando = null;
      _erro = null;
      _qtdCtrl.clear();
      _minCtrl.text = '$kEstoqueBaixoLimite';
      _localCtrl.clear();
      _nfCtrl.clear();
      _fornecedor = null;
    });
  }

  Future<void> _salvar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final fornecedor = _fornecedor;
    if (fornecedor == null) return; // o validator do dropdown já avisou

    final vm = context.read<EstoqueViewModel>();
    final editando = _editando;
    final dados = Estoque(
      id: editando?.id,
      quantidadeAtual: int.parse(_qtdCtrl.text.trim()),
      quantidadeMinima: int.parse(_minCtrl.text.trim()),
      localizacao: _localCtrl.text.trim(),
      produtoId: widget.produto.id,
      fornecedorId: fornecedor.id,
      notaFiscal: _nfCtrl.text.trim(),
    );

    setState(() => _erro = null);
    final ok = editando == null
        ? await vm.registrarEntrada(dados)
        : await vm.atualizarLote(dados);
    if (!mounted) return;

    if (ok) {
      final mensagem =
      editando == null ? 'Entrada registrada.' : 'Lote ajustado.';
      // Pega o messenger antes de fechar o modal para exibir o aviso depois.
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(mensagem),
          backgroundColor: AppTheme.sucesso,
          behavior: SnackBarBehavior.floating,
        ));
    } else {
      setState(() => _erro = vm.errorMessage ?? 'Não foi possível salvar.');
      vm.limparErro();
    }
  }

  Future<void> _excluirLote(Estoque lote) async {
    final confirmado = await confirmar(
      context,
      titulo: 'Excluir lote',
      mensagem:
      'Excluir o lote #${lote.id} (${lote.quantidadeAtual} un)? O saldo do produto será reduzido.',
      textoConfirmar: 'Excluir',
      destrutivo: true,
    );
    if (!confirmado || !mounted) return;

    final vm = context.read<EstoqueViewModel>();
    final ok = await vm.excluirLote(lote);
    if (!mounted) return;
    if (ok) {
      // A lista de lotes e o saldo já foram recarregados pelo ViewModel.
      if (_editando?.id == lote.id) _cancelarEdicao();
    } else {
      setState(() => _erro = vm.errorMessage ?? 'Não foi possível excluir o lote.');
      vm.limparErro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final produtoVm = context.watch<ProdutoViewModel>();
    final estoqueVm = context.watch<EstoqueViewModel>();
    final fornecedores = context.watch<FornecedorViewModel>().fornecedores;

    // Saldo sempre atualizado (o ViewModel recarrega após cada operação).
    final atual = produtoVm.produtoPorId(widget.produto.id) ?? widget.produto;
    final lotes = estoqueVm.lotesDoProduto(atual.id);
    final editando = _editando;
    final salvando = estoqueVm.isLoading;
    final erro = _erro;
    final fornecedorSelecionado =
    fornecedores.contains(_fornecedor) ? _fornecedor : null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              atual.nome,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Text('Saldo atual: '),
                EstoqueBadge(produto: atual),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              editando == null ? 'Registrar entrada' : 'Ajustar lote #${editando.id}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (editando != null) ...[
              const SizedBox(height: 6),
              Text(
                'A API não devolve fornecedor nem nota fiscal do lote: informe-os novamente para salvar o ajuste.',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
            ],
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _qtdCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    decoration: AppTheme.input(
                      editando == null ? 'Quantidade que entrou' : 'Quantidade do lote',
                      prefixIcon: const Icon(Icons.add_box_outlined),
                    ),
                    // O mínimo aceito (regra da API) é definido pelo ViewModel.
                    validator: (v) => Validators.inteiro(
                      v,
                      minimo: estoqueVm.quantidadeMinimaDoLote(
                        novaEntrada: editando == null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _minCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.next,
                    decoration: AppTheme.input(
                      'Quantidade mínima',
                      prefixIcon: const Icon(Icons.low_priority),
                    ),
                    validator: (v) =>
                        Validators.inteiro(v, minimo: 0, campo: 'A quantidade mínima'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _localCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: AppTheme.input(
                      'Localização',
                      hint: 'Ex: Prateleira A3',
                      prefixIcon: const Icon(Icons.place_outlined),
                    ),
                    validator: (v) => Validators.obrigatorio(v, 'A localização'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nfCtrl,
                    textInputAction: TextInputAction.done,
                    decoration: AppTheme.input(
                      'Nota fiscal',
                      prefixIcon: const Icon(Icons.receipt_long_outlined),
                    ),
                    validator: (v) => Validators.obrigatorio(v, 'A nota fiscal'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<Fornecedor>(
                    value: fornecedorSelecionado,
                    isExpanded: true,
                    decoration: AppTheme.input(
                      'Fornecedor',
                      prefixIcon: const Icon(Icons.local_shipping_outlined),
                      helper: fornecedores.isEmpty
                          ? 'Nenhum fornecedor cadastrado. Cadastre em Perfil > Gerenciar Fornecedores.'
                          : null,
                    ),
                    hint: const Text('Selecione'),
                    items: [
                      for (final f in fornecedores)
                        DropdownMenuItem<Fornecedor>(
                          value: f,
                          child: Text(f.razaoSocial,
                              overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (f) => setState(() => _fornecedor = f),
                    validator: (f) =>
                    f == null ? 'Selecione o fornecedor.' : null,
                  ),
                ],
              ),
            ),
            if (erro != null) ...[
              const SizedBox(height: 12),
              ErroInline(mensagem: erro),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                if (editando != null) ...[
                  OutlinedButton(
                    onPressed: salvando ? null : _cancelarEdicao,
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton(
                    onPressed: salvando ? null : _salvar,
                    child: salvando
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : Text(editando == null
                        ? 'Registrar entrada'
                        : 'Salvar ajuste'),
                  ),
                ),
              ],
            ),
            if (lotes.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(
                'Lotes deste produto',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              for (final lote in lotes)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.inventory_outlined),
                  title: Text('Lote #${lote.id} · ${lote.quantidadeAtual} un'),
                  subtitle: Text(
                    'Mín. ${lote.quantidadeMinima} · ${lote.localizacao}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Ajustar lote',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: salvando ? null : () => _iniciarEdicao(lote),
                      ),
                      IconButton(
                        tooltip: 'Excluir lote',
                        icon: const Icon(Icons.delete_outline,
                            color: AppTheme.perigo),
                        onPressed: salvando ? null : () => _excluirLote(lote),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}