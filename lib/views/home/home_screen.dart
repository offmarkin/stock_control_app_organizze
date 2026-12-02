import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/categoria_viewmodel.dart';
import '../../viewmodels/cliente_viewmodel.dart';
import '../../viewmodels/fornecedor_viewmodel.dart';
import '../../viewmodels/pedido_viewmodel.dart';
import '../../viewmodels/produto_viewmodel.dart';
import '../estoque/estoque_screen.dart';
import '../pedidos/pedidos_screen.dart';
import '../perfil/perfil_screen.dart';
import '../produtos/produtos_screen.dart';
import 'dashboard_tab.dart';

/// Estrutura principal com navegação por abas (NavigationBar):
/// Início, Produtos, Estoque, Pedidos e Perfil.
///
/// >>> Se o seu projeto já tem uma Home, basta incluir nas suas abas:
/// `ProdutosScreen()`, `EstoqueScreen()`, `PedidosScreen()` e `PerfilScreen()`,
/// e chamar o carregamento inicial de [_carregarTudo].
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _indice = 0;

  @override
  void initState() {
    super.initState();
    // Carrega os dados assim que a Home aparece.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carregarTudo();
    });
  }

  /// Busca na API todas as listas usadas pelo app, em paralelo.
  Future<void> _carregarTudo() async {
    await Future.wait<bool>([
      context.read<ProdutoViewModel>().carregar(),
      context.read<PedidoViewModel>().carregar(),
      context.read<CategoriaViewModel>().carregar(),
      context.read<FornecedorViewModel>().carregar(),
      context.read<ClienteViewModel>().carregar(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack mantém cada aba viva (preserva rolagem e busca digitada).
      body: IndexedStack(
        index: _indice,
        children: [
          DashboardTab(
            onAtualizar: _carregarTudo,
            onIrPara: (i) => setState(() => _indice = i),
          ),
          const ProdutosScreen(),
          const EstoqueScreen(),
          const PedidosScreen(),
          const PerfilScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Produtos',
          ),
          NavigationDestination(
            icon: Icon(Icons.warehouse_outlined),
            selectedIcon: Icon(Icons.warehouse),
            label: 'Estoque',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Pedidos',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}