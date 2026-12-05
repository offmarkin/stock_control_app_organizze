import 'package:flutter/foundation.dart';

import 'validacao_de_formulario.dart';

/// ViewModel de sessão (versão mínima, apenas local).
///
/// >>> Se o seu projeto já tem um `AuthViewModel`, mantenha o seu e apague este.
/// As telas novas só precisam de: `logado`, `nomeUsuario`, `email` e `sair()`.
class AuthViewModel extends ChangeNotifier with ValidacaoDeFormulario {
  String? _email;
  String? _nome;
  bool _entrando = false;
  String? _errorMessage;

  bool get logado => _email != null;
  String get email => _email ?? '';
  String get nomeUsuario => _nome ?? 'Usuário';

  /// true enquanto o login está em andamento (a View desabilita o botão).
  bool get entrando => _entrando;

  /// Motivo da última tentativa de login recusada, ou null.
  String? get errorMessage => _errorMessage;

  // ------------------------------------------------------- validação (View)

  String? validarEmail(String? valor) {
    final vazio = obrigatorio(valor, 'O e-mail');
    if (vazio != null) return vazio;
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(valor!.trim());
    return ok ? null : 'Informe um e-mail válido.';
  }

  String? validarSenha(String? valor) => obrigatorio(valor, 'A senha');

  // ----------------------------------------------------------------- comandos

  /// Login simulado (sem backend de autenticação na API atual).
  /// Retorna false (e preenche `errorMessage`) se e-mail ou senha estiverem vazios.
  Future<bool> entrar({required String email, required String senha}) async {
    _errorMessage = null;
    if (email.trim().isEmpty || senha.isEmpty) {
      _errorMessage = 'Informe o e-mail e a senha.';
      notifyListeners();
      return false;
    }

    _entrando = true;
    notifyListeners();
    try {
      _email = email.trim();
      final parteLocal = _email!.split('@').first;
      _nome = parteLocal.isEmpty
          ? 'Usuário'
          : '${parteLocal[0].toUpperCase()}${parteLocal.substring(1)}';
      return true;
    } finally {
      _entrando = false;
      notifyListeners();
    }
  }

  /// Limpa a sessão. O `AuthGate` (main.dart) reage e volta para a TelaAcessoPage.
  void sair() {
    _email = null;
    _nome = null;
    _errorMessage = null;
    notifyListeners();
  }
}
