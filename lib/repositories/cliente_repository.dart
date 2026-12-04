import '../models/cliente.dart';
import '../services/cliente_service.dart';
import 'base_repository.dart';

/// Acesso aos dados de clientes (`/clientes`).
class ClienteRepository extends BaseRepository {
  ClienteRepository(this._service);

  final ClienteService _service;

  Future<List<Cliente>> listar() async {
    final resposta = await enviar(_service.listar);
    return lista(resposta).map(Cliente.fromJson).toList();
  }

  Future<Cliente> criar(Cliente cliente) async {
    final resposta = await enviar(() => _service.criar(cliente.toJson()));
    return Cliente.fromJson(objeto(resposta));
  }

  Future<Cliente> atualizar(Cliente cliente) async {
    final id = exigirId(cliente.id, 'Cliente');
    final resposta = await enviar(
      () => _service.atualizar(id, cliente.toJson()),
    );
    return Cliente.fromJson(objeto(resposta));
  }

  Future<void> excluir(int id) async {
    await enviar(() => _service.excluir(id));
  }
}
