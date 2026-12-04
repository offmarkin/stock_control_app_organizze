import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_theme.dart';
import '../../utils/validators.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../widgets/app_snackbar.dart';

/// Tela de acesso (login).
///
/// >>> Se o seu projeto já tem a `TelaAcessoPage`, mantenha a sua e apague esta.
/// Esta versão é mínima: ao entrar, o `AuthGate` (main.dart) troca sozinho
/// para a Home, então não há navegação manual aqui.
class TelaAcessoPage extends StatefulWidget {
  const TelaAcessoPage({super.key});

  @override
  State<TelaAcessoPage> createState() => _TelaAcessoPageState();
}

class _TelaAcessoPageState extends State<TelaAcessoPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _senhaCtrl = TextEditingController();
  bool _ocultarSenha = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final auth = context.read<AuthViewModel>();
    final ok = await auth.entrar(email: _emailCtrl.text, senha: _senhaCtrl.text);
    // Se o login der certo esta tela é substituída pela Home (AuthGate).
    if (!ok && mounted) {
      AppSnackBar.erro(context, auth.errorMessage ?? 'Não foi possível entrar.');
    }
  }

  @override
  Widget build(BuildContext context) {
    // O estado "entrando" é do ViewModel; a View só o exibe.
    final entrando = context.select<AuthViewModel, bool>((a) => a.entrando);

    return Scaffold(
      backgroundColor: AppTheme.verdeEscuro,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 38,
                  backgroundColor: AppTheme.verdeMedio,
                  child: Icon(Icons.inventory_2_outlined,
                      size: 40, color: Colors.white),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Controle de Estoque\ne Pedidos',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 28),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: AppTheme.input(
                              'E-mail',
                              prefixIcon: const Icon(Icons.mail_outline),
                            ),
                            validator: Validators.email,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _senhaCtrl,
                            obscureText: _ocultarSenha,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _entrar(),
                            decoration: AppTheme.input(
                              'Senha',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: _ocultarSenha
                                    ? 'Mostrar senha'
                                    : 'Ocultar senha',
                                icon: Icon(_ocultarSenha
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined),
                                onPressed: () => setState(
                                        () => _ocultarSenha = !_ocultarSenha),
                              ),
                            ),
                            validator: (v) =>
                                Validators.obrigatorio(v, 'A senha'),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: FilledButton(
                              onPressed: entrando ? null : _entrar,
                              child: entrando
                                  ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                                  : const Text('Entrar'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}