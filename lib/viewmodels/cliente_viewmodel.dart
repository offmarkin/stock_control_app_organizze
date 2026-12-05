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

  // ------------------------------------------------------- validação (View)

  /// CPF obrigatório; a regra dos 11 dígitos é do Model [Cliente].
  String? validarCpf(String? valor) {
    final vazio = obrigatorio(valor, 'O CPF');
    if (vazio != null) return vazio;
    if (!Cliente.cpfValido(valor!)) {
      return 'O CPF deve conter exatamente ${Cliente.cpfDigitos} dígitos.';
    }
    return null;
  }

  String? validarEndereco(String? valor) => obrigatorio(valor, 'O endereço');

  // ----------------------------------------------------------------- comandos

  Future<bool> carregar() => executar(() async {
    _clientes = await _repo.listar();
    _ordenar();
  });

  /// Cria (id nulo) ou atualiza (id preenchido) a partir dos textos digitados
  /// e recarrega a lista. O [Cliente] é montado aqui, não na View.
  Future<bool> salvar({
    int? id,
    required String cpf,
    required String endereco,
  }) => executar(() async {
    final cliente = Cliente(id: id, cpf: cpf, enderecoCompleto: endereco);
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
