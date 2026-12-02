import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/api_constants.dart';
import '../../constants/app_theme.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../cadastros/categorias_screen.dart';
import '../cadastros/clientes_screen.dart';
import '../cadastros/fornecedores_screen.dart';
import '../widgets/confirm_dialog.dart';

/// Perfil do usuário logado + hub de cadastros auxiliares + botão "Sair".
class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  void _abrir(BuildContext context, Widget tela) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => tela));
  }

  Future<void> _sair(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final confirmado = await confirmar(
      context,
      titulo: 'Sair',
      mensagem: 'Deseja encerrar a sessão?',
      textoConfirmar: 'Sair',
      destrutivo: true,
    );
    if (!confirmado) return;
    // Limpa a sessão: o AuthGate (main.dart) volta sozinho para a TelaAcessoPage.
    auth.sair();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil e configurações')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ------------------------------------------------ dados do usuário
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: Colors.white,
            shape: AppTheme.cardShape,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppTheme.verdeEscuro,
                    child: Text(
                      auth.nomeUsuario.isEmpty
                          ? '?'
                          : auth.nomeUsuario[0].toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auth.nomeUsuario,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          auth.email,
                          style: TextStyle(color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ------------------------------------ hub de cadastros auxiliares
          Text(
            'Cadastros auxiliares',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: Colors.white,
            shape: AppTheme.cardShape,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.people_outline,
                      color: AppTheme.verdeEscuro),
                  title: const Text('Gerenciar Clientes'),
                  subtitle: const Text('CPF e endereço'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _abrir(context, const ClientesScreen()),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.category_outlined,
                      color: AppTheme.verdeEscuro),
                  title: const Text('Gerenciar Categorias'),
                  subtitle: const Text('Classificação dos produtos'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _abrir(context, const CategoriasScreen()),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.local_shipping_outlined,
                      color: AppTheme.verdeEscuro),
                  title: const Text('Gerenciar Fornecedores'),
                  subtitle: const Text('Razão social, CNPJ e contato'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _abrir(context, const FornecedoresScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ------------------------------------------------- informações
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            color: Colors.white,
            shape: AppTheme.cardShape,
            child: const ListTile(
              leading: Icon(Icons.dns_outlined, color: AppTheme.verdeEscuro),
              title: Text('Servidor da API'),
              subtitle: Text(
                ApiConstants.usarDadosFicticios
                    ? 'Modo demonstração (dados fictícios, sem API)'
                    : ApiConstants.baseUrl,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ------------------------------------------------------- sair
          SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () => _sair(context),
              style: OutlinedButton.styleFrom(foregroundColor: AppTheme.perigo),
              icon: const Icon(Icons.logout),
              label: const Text('Sair'),
            ),
          ),
        ],
      ),
    );
  }
}