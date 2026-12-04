import '../models/categoria.dart';
import '../services/categoria_service.dart';
import 'base_repository.dart';

/// Acesso aos dados de categorias (`/categorias`).
class CategoriaRepository extends BaseRepository {
  CategoriaRepository(this._service);

  final CategoriaService _service;

  Future<List<Categoria>> listar() async {
    final resposta = await enviar(_service.listar);
    return lista(resposta).map(Categoria.fromJson).toList();
  }

  Future<Categoria> criar(Categoria categoria) async {
    final resposta = await enviar(() => _service.criar(categoria.toJson()));
    return Categoria.fromJson(objeto(resposta));
  }

  Future<Categoria> atualizar(Categoria categoria) async {
    final id = exigirId(categoria.id, 'Categoria');
    final resposta = await enviar(
      () => _service.atualizar(id, categoria.toJson()),
    );
    return Categoria.fromJson(objeto(resposta));
  }

  Future<void> excluir(int id) async {
    await enviar(() => _service.excluir(id));
  }
}
