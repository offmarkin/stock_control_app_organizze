import '../models/fornecedor.dart';
import '../services/fornecedor_service.dart';
import 'base_repository.dart';

/// Acesso aos dados de fornecedores (`/fornecedores`).
class FornecedorRepository extends BaseRepository {
  FornecedorRepository(this._service);

  final FornecedorService _service;

  Future<List<Fornecedor>> listar() async {
    final resposta = await enviar(_service.listar);
    return lista(resposta).map(Fornecedor.fromJson).toList();
  }

  Future<Fornecedor> criar(Fornecedor fornecedor) async {
    final resposta = await enviar(() => _service.criar(fornecedor.toJson()));
    return Fornecedor.fromJson(objeto(resposta));
  }

  Future<Fornecedor> atualizar(Fornecedor fornecedor) async {
    final id = exigirId(fornecedor.id, 'Fornecedor');
    final resposta = await enviar(
      () => _service.atualizar(id, fornecedor.toJson()),
    );
    return Fornecedor.fromJson(objeto(resposta));
  }

  Future<void> excluir(int id) async {
    await enviar(() => _service.excluir(id));
  }
}
