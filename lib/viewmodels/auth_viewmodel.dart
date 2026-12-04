import 'package:flutter/foundation.dart';

/// ViewModel de sessão (versão mínima, apenas local).
///
/// >>> Se o seu projeto já tem um `AuthViewModel`, mantenha o seu e apague este.
/// As telas novas só precisam de: `logado`, `nomeUsuario`, `email` e `sair()`.
class AuthViewModel extends ChangeNotifier {
  String? _email;
  String? _nome;

  bool get logado => _email != null;
  String get email => _email ?? '';
  String get nomeUsuario => _nome ?? 'Usuário';

  /// Login simulado (sem backend de autenticação na API atual).
  Future<bool> entrar({required String email, required String senha}) async {
    if (email.trim().isEmpty || senha.isEmpty) return false;
    _email = email.trim();
    final parteLocal = _email!.split('@').first;
    _nome = parteLocal.isEmpty
        ? 'Usuário'
        : '${parteLocal[0].toUpperCase()}${parteLocal.substring(1)}';
    notifyListeners();
    return true;
  }

  /// Limpa a sessão. O `AuthGate` (main.dart) reage e volta para a TelaAcessoPage.
  void sair() {
    _email = null;
    _nome = null;
    notifyListeners();
  }
}