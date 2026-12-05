import 'dart:collection';

import '../models/fornecedor.dart';
import '../repositories/fornecedor_repository.dart';
import 'base_viewmodel.dart';

/// Estado e comandos dos fornecedores (lista em cache + CRUD).
class FornecedorViewModel extends BaseViewModel {
  FornecedorViewModel(this._repo);

  final FornecedorRepository _repo;
  List<Fornecedor> _fornecedores = [];

  UnmodifiableListView<Fornecedor> get fornecedores =>
      UnmodifiableListView(_fornecedores);

  // ------------------------------------------------------- validação (View)

  String? validarRazaoSocial(String? valor) =>
      obrigatorio(valor, 'A razão social');

  /// CNPJ obrigatório; a regra dos 14 dígitos é do Model [Fornecedor].
  String? validarCnpj(String? valor) {
    final vazio = obrigatorio(valor, 'O CNPJ');
    if (vazio != null) return vazio;
    if (!Fornecedor.cnpjValido(valor!)) {
      return 'O CNPJ deve conter exatamente ${Fornecedor.cnpjDigitos} dígitos.';
    }
    return null;
  }

  String? validarContato(String? valor) =>
      obrigatorio(valor, 'O contato do vendedor');

  // ----------------------------------------------------------------- comandos

  Future<bool> carregar() => executar(() async {
    _fornecedores = await _repo.listar();
    _ordenar();
  });

  /// Cria (id nulo) ou atualiza (id preenchido) a partir dos textos digitados
  /// e recarrega a lista. O [Fornecedor] é montado aqui, não na View.
  Future<bool> salvar({
    int? id,
    required String cnpj,
    required String razaoSocial,
    required String contato,
  }) => executar(() async {
    final fornecedor = Fornecedor(
      id: id,
      cnpj: cnpj,
      razaoSocial: razaoSocial,
      contatoVendedor: contato,
    );
    if (fornecedor.id == null) {
      await _repo.criar(fornecedor);
    } else {
      await _repo.atualizar(fornecedor);
    }
    _fornecedores = await _repo.listar();
    _ordenar();
  });

  Future<bool> excluir(Fornecedor fornecedor) => excluirOtimista(
    lista: _fornecedores,
    item: fornecedor,
    chamadaApi: () => _repo.excluir(fornecedor.id!),
  );

  void _ordenar() => _fornecedores.sort((a, b) =>
      a.razaoSocial.toLowerCase().compareTo(b.razaoSocial.toLowerCase()));
}
