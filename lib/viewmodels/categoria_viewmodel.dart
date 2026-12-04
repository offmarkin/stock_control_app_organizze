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

  Future<bool> carregar() => executar(() async {
        _categorias = await _repo.listar();
        _ordenar();
      });

  /// Cria (id nulo) ou atualiza (id preenchido) e recarrega a lista.
  Future<bool> salvar(Categoria categoria) => executar(() async {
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
