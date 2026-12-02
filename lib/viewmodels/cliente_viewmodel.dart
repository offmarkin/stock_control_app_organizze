import 'dart:collection';

import '../models/cliente.dart';
import '../repositories/cliente_repository.dart';
import 'base_viewmodel.dart';

/// Estado e comandos dos clientes (lista em cache + CRUD).
class ClienteViewModel extends BaseViewModel {
  ClienteViewModel(this._repo);

  final ClienteRepository _repo;
  List<Cliente> _clientes = [];

  UnmodifiableListView<Cliente> get clientes => UnmodifiableListView(_clientes);

  Future<bool> carregar() => executar(() async {
    _clientes = await _repo.listar();
    _ordenar();
  });

  /// Cria (id nulo) ou atualiza (id preenchido) e recarrega a lista.
  Future<bool> salvar(Cliente cliente) => executar(() async {
    if (cliente.id == null) {
      await _repo.criar(cliente);
    } else {
      await _repo.atualizar(cliente);
    }
    _clientes = await _repo.listar();
    _ordenar();
  });

  Future<bool> excluir(Cliente cliente) => excluirOtimista(
    lista: _clientes,
    item: cliente,
    chamadaApi: () => _repo.excluir(cliente.id!),
  );

  void _ordenar() => _clientes.sort((a, b) => (a.id ?? 0).compareTo(b.id ?? 0));
}