import '../models/estoque.dart';
import '../services/estoque_service.dart';
import 'base_repository.dart';

/// Acesso aos lotes/entradas de estoque (`/estoques`).
class EstoqueRepository extends BaseRepository {
  EstoqueRepository(this._service);

  final EstoqueService _service;

  Future<List<Estoque>> listar() async {
    final resposta = await enviar(_service.listar);
    return lista(resposta).map(Estoque.fromJson).toList();
  }

  Future<Estoque> buscarPorId(int id) async {
    final resposta = await enviar(() => _service.buscarPorId(id));
    return Estoque.fromJson(objeto(resposta));
  }

  /// POST /estoques: registra uma nova entrada e soma ao saldo do produto.
  Future<Estoque> registrarEntrada(Estoque entrada) async {
    final resposta = await enviar(() => _service.criar(entrada.toJson()));
    return Estoque.fromJson(objeto(resposta));
  }

  /// PUT /estoques/{id}: ajusta um lote (o saldo muda pela diferença).
  Future<Estoque> atualizar(Estoque lote) async {
    final id = exigirId(lote.id, 'Lote');
    final resposta = await enviar(() => _service.atualizar(id, lote.toJson()));
    return Estoque.fromJson(objeto(resposta));
  }

  /// DELETE /estoques/{id}: a API recusa se o saldo global ficaria negativo.
  Future<void> excluir(int id) async {
    await enviar(() => _service.excluir(id));
  }
}
