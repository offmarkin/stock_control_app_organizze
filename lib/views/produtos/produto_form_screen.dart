import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../constants/app_theme.dart';
import '../../models/categoria.dart';
import '../../models/produto.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../viewmodels/categoria_viewmodel.dart';
import '../../viewmodels/produto_viewmodel.dart';
import '../widgets/app_snackbar.dart';
import '../widgets/confirm_dialog.dart';

/// Formulário de cadastro/edição de produto.
///
/// Os campos seguem o `ProdutoRequestDTO` da API: SKU, nome, preço de venda,
/// unidade de medida, quantidade em estoque e categoria (carregada da API).
/// Quando [produto] é nulo é um cadastro novo; caso contrário, edição.
class ProdutoFormScreen extends StatefulWidget {
  const ProdutoFormScreen({super.key, this.produto});

  final Produto? produto;

  @override
  State<ProdutoFormScreen> createState() => _ProdutoFormScreenState();
}

class _ProdutoFormScreenState extends State<ProdutoFormScreen> {
  static const List<String> _unidadesPadrao = ['UN', 'KG', 'L', 'CX', 'PCT', 'M'];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _precoCtrl;
  late final TextEditingController _qtdCtrl;

  Categoria? _categoria;
  late String _unidade;

  bool get _editando => widget.produto != null;

  @override
  void initState() {
    super.initState();
    final p = widget.produto;
    _nomeCtrl = TextEditingController(text: p?.nome ?? '');
    _skuCtrl = TextEditingController(text: p?.sku ?? '');
    _precoCtrl = TextEditingController(
      text: p == null ? '' : p.preco.toStringAsFixed(2).replaceAll('.', ','),
    );
    _qtdCtrl = TextEditingController(text: (p?.quantidade ?? 0).toString());
    _categoria = p?.categoria;
    final unidade = p?.unidadeMedida;
    _unidade = (unidade != null && unidade.isNotEmpty) ? unidade : 'UN';

    // Garante categorias atualizadas para o dropdown.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CategoriaViewModel>().carregar();
    });
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _skuCtrl.dispose();
    _precoCtrl.dispose();
    _qtdCtrl.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final categoria = _categoria;
    if (categoria == null) return; // o validator do dropdown já avisou

    final vm = context.read<ProdutoViewModel>();
    final produto = Produto(
      id: widget.produto?.id,
      nome: _nomeCtrl.text.trim(),
      sku: _skuCtrl.text.trim(),
      preco: Formatters.lerPreco(_precoCtrl.text) ?? 0,
      quantidade: int.parse(_qtdCtrl.text.trim()),
      categoria: categoria,
      unidadeMedida: _unidade,
    );

    final ok = await vm.salvar(produto);
    if (!mounted) return;
    if (ok) {
      AppSnackBar.sucesso(
          context, _editando ? 'Produto atualizado.' : 'Produto cadastrado.');
      Navigator.of(context).pop();
    } else {
      AppSnackBar.erro(
          context, vm.errorMessage ?? 'Não foi possível salvar o produto.');
      vm.limparErro();
    }
  }

  Future<void> _excluir() async {
    final produto = widget.produto;
    if (produto == null) return;
    final vm = context.read<ProdutoViewModel>();
    final confirmado = await confirmar(
      context,
      titulo: 'Excluir produto',
      mensagem: 'Deseja excluir "${produto.nome}"? Esta ação não pode ser desfeita.',
      textoConfirmar: 'Excluir',
      destrutivo: true,
    );
    if (!confirmado || !mounted) return;

    final ok = await vm.excluir(produto);
    if (!mounted) return;
    if (ok) {
      AppSnackBar.sucesso(context, '"${produto.nome}" foi excluído.');
      Navigator.of(context).pop();
    } else {
      AppSnackBar.erro(
          context, vm.errorMessage ?? 'Não foi possível excluir o produto.');
      vm.limparErro();
    }
  }

  @override
  Widget build(BuildContext context) {
    final salvando = context.watch<ProdutoViewModel>().isLoading;
    final categorias = context.watch<CategoriaViewModel>().categorias;
    // O Dropdown exige que o valor exista na lista; se a categoria do produto
    // ainda não chegou da API, mostramos o campo vazio até carregar.
    final categoriaSelecionada =
    categorias.contains(_categoria) ? _categoria : null;
    final unidades = _unidadesPadrao.contains(_unidade)
        ? _unidadesPadrao
        : [..._unidadesPadrao, _unidade];
    final faltamDadosNaEdicao = _editando && widget.produto?.sku == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar produto' : 'Novo produto'),
        actions: [
          if (_editando)
            IconButton(
              tooltip: 'Excluir produto',
              icon: const Icon(Icons.delete_outline),
              onPressed: salvando ? null : _excluir,
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (faltamDadosNaEdicao) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.alertaFundo,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: AppTheme.alerta),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'A API não devolve SKU nem unidade de medida na consulta. '
                              'Informe-os novamente para salvar a edição.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _nomeCtrl,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: AppTheme.input('Nome',
                    prefixIcon: const Icon(Icons.label_outline)),
                validator: (v) => Validators.obrigatorio(v, 'O nome'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _skuCtrl,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                decoration: AppTheme.input('SKU',
                    hint: 'Ex: MOUSE-001',
                    helper: 'Código único do produto (máx. 20 caracteres).',
                    prefixIcon: const Icon(Icons.qr_code_2)),
                validator: (v) => Validators.tamanhoMaximo(v, 20, 'O SKU'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _precoCtrl,
                textInputAction: TextInputAction.next,
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: AppTheme.input('Preço de venda (R\$)',
                    hint: '0,00',
                    prefixIcon: const Icon(Icons.attach_money)),
                validator: Validators.preco,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _unidade,
                isExpanded: true,
                decoration: AppTheme.input('Unidade de medida',
                    prefixIcon: const Icon(Icons.straighten)),
                items: [
                  for (final u in unidades)
                    DropdownMenuItem<String>(value: u, child: Text(u)),
                ],
                onChanged: (valor) {
                  if (valor != null) setState(() => _unidade = valor);
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _qtdCtrl,
                textInputAction: TextInputAction.done,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: AppTheme.input(
                  _editando ? 'Quantidade em estoque' : 'Quantidade inicial em estoque',
                  prefixIcon: const Icon(Icons.numbers),
                ),
                validator: (v) => Validators.inteiro(v, minimo: 0),
              ),
              const SizedBox(height: 14),
              // Categorias carregadas dinamicamente da API.
              DropdownButtonFormField<Categoria>(
                value: categoriaSelecionada,
                isExpanded: true,
                decoration: AppTheme.input(
                  'Categoria',
                  prefixIcon: const Icon(Icons.category_outlined),
                  helper: categorias.isEmpty
                      ? 'Nenhuma categoria cadastrada. Cadastre em Perfil > Gerenciar Categorias.'
                      : null,
                ),
                hint: const Text('Selecione'),
                items: [
                  for (final c in categorias)
                    DropdownMenuItem<Categoria>(
                      value: c,
                      child: Text(c.nome, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (c) => setState(() => _categoria = c),
                validator: (c) => c == null ? 'Selecione uma categoria.' : null,
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: salvando ? null : _salvar,
                  icon: salvando
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(Icons.save_outlined),
                  label: Text(_editando ? 'Salvar alterações' : 'Cadastrar produto'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}