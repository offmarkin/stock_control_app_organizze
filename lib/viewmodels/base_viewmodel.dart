import 'package:flutter/foundation.dart';

import '../repositories/api_exception.dart';
import 'erro_de_validacao.dart';
import 'validacao_de_formulario.dart';

/// Base dos ViewModels: estado de carregamento, mensagem de erro, um executor
/// que padroniza o try/catch de todas as ações e as validações de formulário
/// ([ValidacaoDeFormulario]).
///
/// Fluxo típico numa View:
///   final ok = await vm.salvar(...);
///   if (!ok) mostrarSnackBarVermelho(vm.errorMessage);
abstract class BaseViewModel extends ChangeNotifier
    with ValidacaoDeFormulario {
  bool _isLoading = false;
  String? _errorMessage;
  bool _descartado = false;

  /// true enquanto uma ação está em andamento.
  bool get isLoading => _isLoading;

  /// Última mensagem de erro (já amigável), ou null.
  String? get errorMessage => _errorMessage;

  /// Executa [acao] controlando `isLoading`/`errorMessage` e notificando a UI.
  /// Retorna true se terminou sem erro. Falhas de rede e erros de regra de
  /// negócio da API chegam como [ApiException]; entradas que o ViewModel não
  /// aceita chegam como [ErroDeValidacao]. As duas viram `errorMessage`.
  @protected
  Future<bool> executar(
      Future<void> Function() acao, {
        bool carregando = true,
      }) async {
    if (carregando) _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await acao();
      return true;
    } on ErroDeValidacao catch (e) {
      _errorMessage = e.message;
      return false;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Ocorreu um erro inesperado. Tente novamente.';
      return false;
    } finally {
      if (carregando) _isLoading = false;
      notifyListeners();
    }
  }

  /// Exclusão otimista: remove [item] da [lista] imediatamente (a UI some com o
  /// item na hora, o que é exigido pelo `Dismissible`), chama a API e, se falhar,
  /// devolve o item à posição original e preenche `errorMessage`.
  @protected
  Future<bool> excluirOtimista<T>({
    required List<T> lista,
    required T item,
    required Future<void> Function() chamadaApi,
  }) async {
    final indice = lista.indexOf(item);
    if (indice >= 0) lista.removeAt(indice);
    _errorMessage = null;
    notifyListeners();
    try {
      await chamadaApi();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Ocorreu um erro inesperado. Tente novamente.';
    }
    if (indice >= 0) lista.insert(indice, item); // desfaz a remoção
    notifyListeners();
    return false;
  }

  /// Limpa a mensagem de erro (chamado pela View depois de exibi-la).
  void limparErro() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_descartado) super.notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}