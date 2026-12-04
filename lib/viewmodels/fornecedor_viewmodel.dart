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

  Future<bool> carregar() => executar(() async {
    _fornecedores = await _repo.listar();
    _ordenar();
  });

  /// Cria (id nulo) ou atualiza (id preenchido) e recarrega a lista.
  Future<bool> salvar(Fornecedor fornecedor) => executar(() async {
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