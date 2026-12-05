import 'dart:collection';

import '../models/categoria.dart';
import '../repositories/categoria_repository.dart';
import 'base_viewmodel.dart';

/// Estado e comandos das categorias (lista em cache + CRUD).
class CategoriaViewModel extends BaseViewModel {
  CategoriaViewModel(this._repo);

  final CategoriaRepository _repo;
  List<Categoria> _categorias = [];

  UnmodifiableListView<Categoria> get categorias =>
      UnmodifiableListView(_categorias);

  // ------------------------------------------------------- validação (View)

  /// Nome obrigatório e dentro dos limites de tamanho definidos no Model.
  String? validarNome(String? valor) {
    final vazio = obrigatorio(valor, 'O nome');
    if (vazio != null) return vazio;
    if (!Categoria.nomeValido(valor!)) {
      return 'O nome deve ter entre ${Categoria.nomeTamanhoMinimo} e '
          '${Categoria.nomeTamanhoMaximo} caracteres.';
    }
    return null;
  }

  // ----------------------------------------------------------------- comandos

  Future<bool> carregar() => executar(() async {
        _categorias = await _repo.listar();
        _ordenar();
      });

  /// Cria (id nulo) ou atualiza (id preenchido) a partir do texto digitado e
  /// recarrega a lista. O [Categoria] é montado aqui, não na View.
  Future<bool> salvar({int? id, required String nome}) => executar(() async {
        final categoria = Categoria(id: id, nome: nome.trim());
        if (categoria.id == null) {
          await _repo.criar(categoria);
        } else {
          await _repo.atualizar(categoria);
        }
        _categorias = await _repo.listar();
        _ordenar();
      });

  Future<bool> excluir(Categoria categoria) => excluirOtimista(
        lista: _categorias,
        item: categoria,
        chamadaApi: () => _repo.excluir(categoria.id!),
      );

  void _ordenar() => _categorias
      .sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
}
