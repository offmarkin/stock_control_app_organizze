import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'constants/app_theme.dart';
import 'repositories/categoria_repository.dart';
import 'repositories/cliente_repository.dart';
import 'repositories/estoque_repository.dart';
import 'repositories/fornecedor_repository.dart';
import 'repositories/item_pedido_repository.dart';
import 'repositories/pagamento_repository.dart';
import 'repositories/pedido_repository.dart';
import 'repositories/produto_repository.dart';
import 'services/api_client.dart';
import 'services/categoria_service.dart';
import 'services/cliente_service.dart';
import 'services/estoque_service.dart';
import 'services/fornecedor_service.dart';
import 'services/item_pedido_service.dart';
import 'services/pagamento_service.dart';
import 'services/pedido_service.dart';
import 'services/produto_service.dart';
import 'usecases/pagar_pedido_use_case.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/categoria_viewmodel.dart';
import 'viewmodels/cliente_viewmodel.dart';
import 'viewmodels/estoque_viewmodel.dart';
import 'viewmodels/fornecedor_viewmodel.dart';
import 'viewmodels/home_viewmodel.dart';
import 'viewmodels/novo_pedido_viewmodel.dart';
import 'viewmodels/pedido_viewmodel.dart';
import 'viewmodels/produto_viewmodel.dart';
import 'views/auth/tela_acesso_page.dart';
import 'views/home/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EstoquePedidosApp());
}

/// Raiz do app. Monta as dependências uma única vez (service -> repository ->
/// caso de uso) e as entrega aos ViewModels pelo [MultiProvider]. Os
/// ViewModels recebem só repositórios e casos de uso: nenhum depende de outro
/// ViewModel.
class EstoquePedidosApp extends StatefulWidget {
  const EstoquePedidosApp({super.key});

  @override
  State<EstoquePedidosApp> createState() => _EstoquePedidosAppState();
}

class _EstoquePedidosAppState extends State<EstoquePedidosApp> {
  // ------------------------------------------------ camada de dados (1 vez)
  late final ApiClient _api;
  late final CategoriaRepository _categoriaRepo;
  late final FornecedorRepository _fornecedorRepo;
  late final ClienteRepository _clienteRepo;
  late final ProdutoRepository _produtoRepo;
  late final EstoqueRepository _estoqueRepo;
  late final PedidoRepository _pedidoRepo;
  late final ItemPedidoRepository _itemPedidoRepo;
  late final PagamentoRepository _pagamentoRepo;

  // ------------------------------------------- casos de uso (lógica reutilizada)
  late final PagarPedidoUseCase _pagarPedido;

  @override
  void initState() {
    super.initState();
    _api = ApiClient();
    _categoriaRepo = CategoriaRepository(CategoriaService(_api));
    _fornecedorRepo = FornecedorRepository(FornecedorService(_api));
    _clienteRepo = ClienteRepository(ClienteService(_api));
    _produtoRepo = ProdutoRepository(ProdutoService(_api));
    _estoqueRepo = EstoqueRepository(EstoqueService(_api));
    _pedidoRepo = PedidoRepository(PedidoService(_api));
    _itemPedidoRepo = ItemPedidoRepository(ItemPedidoService(_api));
    _pagamentoRepo = PagamentoRepository(PagamentoService(_api));
    _pagarPedido = PagarPedidoUseCase(_pedidoRepo, _pagamentoRepo);
  }

  @override
  void dispose() {
    _produtoRepo.dispose();
    _pedidoRepo.dispose();
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Sessão do usuário.
        ChangeNotifierProvider(create: (_) => AuthViewModel()),

        // Cadastros base.
        ChangeNotifierProvider(create: (_) => CategoriaViewModel(_categoriaRepo)),
        ChangeNotifierProvider(
            create: (_) => FornecedorViewModel(_fornecedorRepo)),
        ChangeNotifierProvider(create: (_) => ClienteViewModel(_clienteRepo)),

        // Produtos: a lista vem do ProdutoRepository (fonte da verdade, com
        // cache e stream); Home, Estoque e Novo Pedido atualizam o repositório e
        // este ViewModel acompanha.
        ChangeNotifierProvider(create: (_) => ProdutoViewModel(_produtoRepo)),

        // Estoque: depois de cada entrada/ajuste recarrega o saldo no repositório
        // de produtos.
        ChangeNotifierProvider(
          create: (_) => EstoqueViewModel(_estoqueRepo, _produtoRepo),
        ),

        // Pedidos: listagem, cancelamento e pagamento (via caso de uso).
        ChangeNotifierProvider(
          create: (_) => PedidoViewModel(_pedidoRepo, _pagarPedido),
        ),

        // Fluxo "Novo pedido": itens baixam estoque e o pagamento usa o mesmo
        // caso de uso da lista de pedidos.
        ChangeNotifierProvider(
          create: (_) => NovoPedidoViewModel(
            _pedidoRepo,
            _itemPedidoRepo,
            _produtoRepo,
            _pagarPedido,
          ),
        ),

        // Home: dispara o carregamento inicial de produtos e pedidos.
        ChangeNotifierProvider(
          create: (_) => HomeViewModel(_produtoRepo, _pedidoRepo),
        ),
      ],
      child: MaterialApp(
        title: 'Controle de Estoque e Pedidos',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AuthGate(),
      ),
    );
  }
}

/// Decide a tela inicial: logado -> Home; deslogado -> TelaAcessoPage.
/// Como observa o [AuthViewModel], o botão "Sair" do Perfil basta para voltar
/// à tela de acesso.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final logado = context.select<AuthViewModel, bool>((auth) => auth.logado);
    return logado ? const HomeScreen() : const TelaAcessoPage();
  }
}