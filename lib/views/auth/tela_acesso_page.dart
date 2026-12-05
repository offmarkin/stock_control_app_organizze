
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_theme.dart';
import '../../utils/validators.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../widgets/login_background.dart';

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
  bool _entrando = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _senhaCtrl.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final auth = context.read<AuthViewModel>();

    setState(() => _entrando = true);

    await auth.entrar(
      email: _emailCtrl.text,
      senha: _senhaCtrl.text,
    );

    if (mounted) setState(() => _entrando = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      // Fundo geométrico
      body: LoginBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),

              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),

                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [

                    // Logo original
                    Image.asset(
                      'assets/logo_fundo_transparente.png',
                      width: 230,
                      height: 140,
                      fit: BoxFit.contain,
                    ),

                    const SizedBox(height: 4),

                    // Nome do aplicativo
                    const Text(
                      'Organizze',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.verdeEscuro,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 6),

                    // Subtítulo
                    const Text(
                      'Controle de Estoque e Pedidos',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF647569),
                        fontSize: 14,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Card de login
                    Card(
                      color: Colors.white,
                      surfaceTintColor: Colors.transparent,
                      elevation: 3,
                      shadowColor: Colors.black12,

                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),

                      child: Padding(
                        padding: const EdgeInsets.all(20),

                        child: Form(
                          key: _formKey,

                          child: Column(
                            children: [

                              // Campo de e-mail
                              TextFormField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,

                                decoration: AppTheme.input(
                                  'E-mail',
                                  prefixIcon: const Icon(
                                    Icons.mail_outline,
                                  ),
                                ),

                                validator: Validators.email,
                              ),

                              const SizedBox(height: 14),

                              // Campo de senha
                              TextFormField(
                                controller: _senhaCtrl,
                                obscureText: _ocultarSenha,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _entrar(),

                                decoration: AppTheme.input(
                                  'Senha',

                                  prefixIcon: const Icon(
                                    Icons.lock_outline,
                                  ),

                                  suffixIcon: IconButton(
                                    tooltip: _ocultarSenha
                                        ? 'Mostrar senha'
                                        : 'Ocultar senha',

                                    icon: Icon(
                                      _ocultarSenha
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),

                                    onPressed: () => setState(
                                      () => _ocultarSenha = !_ocultarSenha,
                                    ),
                                  ),
                                ),

                                validator: (v) =>
                                    Validators.obrigatorio(v, 'A senha'),
                              ),

                              const SizedBox(height: 20),

                              // Botão de entrar
                              SizedBox(
                                width: double.infinity,
                                height: 50,

                                child: FilledButton(
                                  onPressed: _entrando ? null : _entrar,

                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.verdeEscuro,
                                    foregroundColor: Colors.white,
                                  ),

                                  child: _entrando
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
        ),
      ),
    );
  }
}
