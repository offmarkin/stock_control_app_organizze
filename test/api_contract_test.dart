// Testes de contrato entre o app e a API REST (Spring Boot).
//
// Cada teste usa um `MockClient` (do pacote `http`) que devolve JSON no mesmo
// formato dos DTOs da API, inclusive os `_links` do HATEOAS, e confere:
//  - se os models leem as respostas reais (nomes de campo, tipos, datas);
//  - se as requisições saem com método, caminho e corpo corretos;
//  - se os erros da API (`ExceptionResponse`) viram mensagens amigáveis.
//
// Rodar: flutter test test/api_contract_test.dart

import 'dart:async';
import 'dart:convert';

import 'package:estoque_pedidos_app/constants/api_constants.dart';
import 'package:estoque_pedidos_app/models/categoria.dart';
import 'package:estoque_pedidos_app/models/enums.dart';
import 'package:estoque_pedidos_app/models/estoque.dart';
import 'package:estoque_pedidos_app/models/item_pedido.dart';
import 'package:estoque_pedidos_app/models/pagamento.dart';
import 'package:estoque_pedidos_app/models/pedido.dart';
import 'package:estoque_pedidos_app/models/produto.dart';
import 'package:estoque_pedidos_app/repositories/api_exception.dart';
import 'package:estoque_pedidos_app/repositories/estoque_repository.dart';
import 'package:estoque_pedidos_app/repositories/item_pedido_repository.dart';
import 'package:estoque_pedidos_app/repositories/pagamento_repository.dart';
import 'package:estoque_pedidos_app/repositories/pedido_repository.dart';
import 'package:estoque_pedidos_app/repositories/produto_repository.dart';
import 'package:estoque_pedidos_app/services/api_client.dart';
import 'package:estoque_pedidos_app/services/estoque_service.dart';
import 'package:estoque_pedidos_app/services/item_pedido_service.dart';
import 'package:estoque_pedidos_app/services/pagamento_service.dart';
import 'package:estoque_pedidos_app/services/pedido_service.dart';
import 'package:estoque_pedidos_app/services/produto_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// ------------------------------------------------------------------ fixtures
// Formato idêntico ao devolvido pela API (EntityModel do Spring HATEOAS:
// campos do DTO no nível raiz + `_links`).

const Map<String, dynamic> _produtoJson = {
  'id': 1,
  'nome': 'Mouse',
  'preco': 50.0,
  'quantidade': 10,
  'categoria': {'id': 3, 'nome': 'Periféricos'},
  '_links': {
    'self': {'href': 'http://localhost:8080/produtos/1'},
    'lista-produtos': {'href': 'http://localhost:8080/produtos'},
  },
};

const Map<String, dynamic> _pedidoJson = {
  'idPedido': 7,
  'dataPedido': '2026-06-15',
  'status': 'ABERTO',
  'valorTotal': 100.0,
  'cliente': {'id': 1, 'cpf': '12345678901', 'enderecoCompleto': 'Rua A, 10'},
  'itens': [
    {
      'id': 3,
      'quantidade': 2,
      'precoUnitario': 50.0,
      'pedidoId': 7,
      'produtoId': 1,
    },
  ],
  '_links': {
    'self': {'href': 'http://localhost:8080/pedidos/7'},
  },
};

// ------------------------------------------------------------------- helpers

/// "Servidor" falso: registra as requisições recebidas e devolve sempre a
/// mesma resposta ([status] + [corpo] em JSON, ou [corpoBruto] em texto).
class _ServidorFalso {
  _ServidorFalso({this.status = 200, this.corpo, this.corpoBruto});

  final int status;
  final Object? corpo;
  final String? corpoBruto;
  final List<http.Request> requisicoes = [];

  http.Request get ultima => requisicoes.last;

  /// Corpo JSON da última requisição enviada pelo app.
  Map<String, dynamic> get corpoEnviado =>
      jsonDecode(ultima.body) as Map<String, dynamic>;

  ApiClient criarApiClient({String? Function()? tokenProvider}) {
    return ApiClient(
      tokenProvider: tokenProvider,
      client: MockClient((request) async {
        requisicoes.add(request);
        final List<int> bytes;
        if (corpoBruto != null) {
          bytes = utf8.encode(corpoBruto!);
        } else if (corpo == null) {
          bytes = <int>[];
        } else {
          bytes = utf8.encode(jsonEncode(corpo));
        }
        return http.Response.bytes(
          bytes,
          status,
          headers: {'content-type': 'application/hal+json'},
        );
      }),
    );
  }
}

/// ApiClient cujo "servidor" sempre falha com [erro] (timeout, sem rede...).
ApiClient _clienteComFalha(Object erro) =>
    ApiClient(client: MockClient((request) async => throw erro));

Matcher _apiException(String mensagem, {int? status}) => throwsA(
      isA<ApiException>()
          .having((e) => e.message, 'message', mensagem)
          .having((e) => e.statusCode, 'statusCode', status),
    );

void main() {
  group('Configuração', () {
    test('baseUrl é http(s) e não termina com barra', () {
      expect(ApiConstants.baseUrl, startsWith('http'));
      expect(ApiConstants.baseUrl.endsWith('/'), isFalse);
    });

    test('caminhos iguais aos @RequestMapping dos controllers Java', () {
      expect(ApiConstants.produtos, '/produtos');
      expect(ApiConstants.categorias, '/categorias');
      expect(ApiConstants.fornecedores, '/fornecedores');
      expect(ApiConstants.estoques, '/estoques');
      expect(ApiConstants.clientes, '/clientes');
      expect(ApiConstants.pedidos, '/pedidos');
      expect(ApiConstants.itensPedido, '/itens-pedido');
      expect(ApiConstants.pagamentos, '/pagamentos');
    });
  });

  group('Models x DTOs da API', () {
    test('Produto lê o ProdutoResponseDTO e ignora os _links', () {
      final p = Produto.fromJson(_produtoJson);
      expect(p.id, 1);
      expect(p.nome, 'Mouse');
      expect(p.preco, 50.0);
      expect(p.quantidade, 10); // `quantidade` na resposta
      expect(p.categoria?.id, 3);
      expect(p.categoria?.nome, 'Periféricos');
      expect(p.sku, isNull); // a resposta não traz SKU
    });

    test('Produto gera o ProdutoRequestDTO', () {
      const produto = Produto(
        nome: ' Mouse ',
        preco: 49.9,
        quantidade: 7,
        categoria: Categoria(id: 3, nome: 'Periféricos'),
        sku: 'MS-1',
        unidadeMedida: 'UN',
      );
      expect(produto.toJson(), {
        'sku': 'MS-1',
        'nome': 'Mouse',
        'precoVenda': 49.9,
        'unidadeMedida': 'UN',
        'quantidadeEstoque': 7,
        'categoriaId': 3,
      });
    });

    test('Pedido lê o PedidoResponseDTO (idPedido, cliente e itens)', () {
      final pedido = Pedido.fromJson(_pedidoJson);
      expect(pedido.id, 7);
      expect(pedido.status, StatusPedido.aberto);
      expect(pedido.valorTotal, 100.0);
      expect(pedido.dataPedido, DateTime(2026, 6, 15));
      expect(pedido.cliente?.cpf, '12345678901');
      expect(pedido.itens, hasLength(1));
      expect(pedido.itens.single.produtoId, 1);
      expect(pedido.itens.single.subtotal, 100.0);
    });

    test('Pedido aceita data como lista [ano, mês, dia]', () {
      final pedido = Pedido.fromJson({
        ..._pedidoJson,
        'dataPedido': [2026, 6, 15],
      });
      expect(pedido.dataPedido, DateTime(2026, 6, 15));
    });

    test('Pagamento lê o PagamentoResponseDTO (idPagamento)', () {
      final pagamento = Pagamento.fromJson({
        'idPagamento': 9,
        'metodoPagamento': 'CARTAO_CREDITO',
        'dataConfirmacao': '2026-06-15',
        'statusPagamento': 'CONFIRMADO',
        'valorPago': 100.0,
        'pedidoId': 7,
      });
      expect(pagamento.id, 9);
      expect(pagamento.metodoPagamento, MetodoPagamento.cartaoCredito);
      expect(pagamento.statusPagamento, StatusPagamento.confirmado);
      expect(pagamento.valorPago, 100.0);
      expect(pagamento.pedidoId, 7);
    });

    test('Estoque lê o EstoqueResponseDTO com o produto aninhado', () {
      final lote = Estoque.fromJson({
        'id': 4,
        'quantidadeAtual': 10,
        'quantidadeMinima': 5,
        'localizacao': 'Prateleira A3',
        'produto': _produtoJson,
      });
      expect(lote.id, 4);
      expect(lote.produtoId, 1);
      expect(lote.produto?.nome, 'Mouse');
      expect(lote.abaixoDoMinimo, isFalse);
    });
  });

  group('Requisições enviadas à API', () {
    test('GET /produtos devolve a lista', () async {
      final servidor = _ServidorFalso(corpo: [_produtoJson]);
      final repo = ProdutoRepository(ProdutoService(servidor.criarApiClient()));

      final produtos = await repo.listar();

      expect(servidor.ultima.method, 'GET');
      expect(servidor.ultima.url.path, '/produtos');
      expect(produtos.single.nome, 'Mouse');
    });

    test('POST /pedidos envia dataPedido (yyyy-MM-dd) e clienteId', () async {
      final servidor = _ServidorFalso(status: 201, corpo: _pedidoJson);
      final repo = PedidoRepository(PedidoService(servidor.criarApiClient()));

      final pedido = await repo.criar(
        clienteId: 1,
        data: DateTime(2026, 6, 15),
      );

      expect(servidor.ultima.method, 'POST');
      expect(servidor.ultima.url.path, '/pedidos');
      expect(servidor.corpoEnviado, {
        'dataPedido': '2026-06-15',
        'clienteId': 1,
      });
      expect(pedido.id, 7);
    });

    test('PATCH /pedidos/{id}/cancelar', () async {
      final servidor = _ServidorFalso(
        corpo: {..._pedidoJson, 'status': 'CANCELADO'},
      );
      final repo = PedidoRepository(PedidoService(servidor.criarApiClient()));

      final pedido = await repo.cancelar(7);

      expect(servidor.ultima.method, 'PATCH');
      expect(servidor.ultima.url.path, '/pedidos/7/cancelar');
      expect(pedido.status, StatusPedido.cancelado);
    });

    test('POST /itens-pedido envia quantidade, pedidoId e produtoId', () async {
      final servidor = _ServidorFalso(
        status: 201,
        corpo: {
          'id': 3,
          'quantidade': 2,
          'precoUnitario': 50.0,
          'pedidoId': 7,
          'produtoId': 1,
        },
      );
      final repo =
          ItemPedidoRepository(ItemPedidoService(servidor.criarApiClient()));

      await repo.adicionar(
        const ItemPedido(quantidade: 2, pedidoId: 7, produtoId: 1),
      );

      expect(servidor.ultima.method, 'POST');
      expect(servidor.ultima.url.path, '/itens-pedido');
      expect(servidor.corpoEnviado, {
        'quantidade': 2,
        'pedidoId': 7,
        'produtoId': 1,
      });
    });

    test('DELETE /itens-pedido/{id} aceita 204 sem corpo', () async {
      final servidor = _ServidorFalso(status: 204);
      final repo =
          ItemPedidoRepository(ItemPedidoService(servidor.criarApiClient()));

      await repo.remover(3);

      expect(servidor.ultima.method, 'DELETE');
      expect(servidor.ultima.url.path, '/itens-pedido/3');
    });

    test('POST /pagamentos envia o PagamentoRequestDTO', () async {
      final servidor = _ServidorFalso(
        status: 201,
        corpo: {
          'idPagamento': 9,
          'metodoPagamento': 'PIX',
          'dataConfirmacao': '2026-06-15',
          'statusPagamento': 'CONFIRMADO',
          'valorPago': 100.0,
          'pedidoId': 7,
        },
      );
      final repo =
          PagamentoRepository(PagamentoService(servidor.criarApiClient()));

      await repo.registrar(
        Pagamento(
          pedidoId: 7,
          valorPago: 100.0,
          metodoPagamento: MetodoPagamento.pix,
          dataConfirmacao: DateTime(2026, 6, 15),
        ),
      );

      expect(servidor.ultima.method, 'POST');
      expect(servidor.ultima.url.path, '/pagamentos');
      expect(servidor.corpoEnviado, {
        'pedidoId': 7,
        'valorPago': 100.0,
        'metodoPagamento': 'PIX',
        'dataConfirmacao': '2026-06-15',
      });
    });

    test('POST /estoques envia o EstoqueRequestDTO completo', () async {
      final servidor = _ServidorFalso(
        status: 201,
        corpo: {
          'id': 4,
          'quantidadeAtual': 10,
          'quantidadeMinima': 5,
          'localizacao': 'A3',
          'produto': _produtoJson,
        },
      );
      final repo = EstoqueRepository(EstoqueService(servidor.criarApiClient()));

      await repo.registrarEntrada(
        const Estoque(
          quantidadeAtual: 10,
          quantidadeMinima: 5,
          localizacao: 'A3',
          produtoId: 1,
          fornecedorId: 2,
          notaFiscal: 'NF-1',
        ),
      );

      expect(servidor.ultima.method, 'POST');
      expect(servidor.ultima.url.path, '/estoques');
      expect(servidor.corpoEnviado, {
        'quantidadeAtual': 10,
        'quantidadeMinima': 5,
        'localizacao': 'A3',
        'produtoId': 1,
        'fornecedorId': 2,
        'notaFiscal': 'NF-1',
      });
    });

    test('PATCH /produtos/{id}/preco?novoPreco=...', () async {
      final servidor = _ServidorFalso(corpo: _produtoJson);
      final repo = ProdutoRepository(ProdutoService(servidor.criarApiClient()));

      await repo.atualizarPreco(1, 59.9);

      expect(servidor.ultima.method, 'PATCH');
      expect(servidor.ultima.url.path, '/produtos/1/preco');
      expect(servidor.ultima.url.queryParameters['novoPreco'], '59.9');
    });
  });

  group('Cabeçalhos e autenticação', () {
    test('envia JSON e não envia Authorization quando não há token', () async {
      final servidor = _ServidorFalso(corpo: <dynamic>[]);
      await servidor.criarApiClient().get('/produtos');

      expect(servidor.ultima.headers['Accept'], 'application/json');
      expect(servidor.ultima.headers['Content-Type'],
          startsWith('application/json'));
      expect(servidor.ultima.headers.containsKey('Authorization'), isFalse);
    });

    test('envia Authorization: Bearer quando há token', () async {
      final servidor = _ServidorFalso(corpo: <dynamic>[]);
      final api = servidor.criarApiClient(tokenProvider: () => 'abc123');

      await api.get('/produtos');

      expect(servidor.ultima.headers['Authorization'], 'Bearer abc123');
    });
  });

  group('Tratamento de erros (ExceptionResponse da API)', () {
    test('400 de validação mostra só as mensagens dos campos', () async {
      final servidor = _ServidorFalso(status: 400, corpo: {
        'timestamp': '2026-06-15T10:00:00',
        'message': 'Erro de validação: 2 campo(s) inválido(s)',
        'details':
            'sku: O SKU é obrigatório.\nnome: O nome do produto é obrigatório.',
      });
      final repo = ProdutoRepository(ProdutoService(servidor.criarApiClient()));

      await expectLater(
        repo.criar(const Produto(nome: '', preco: 1, quantidade: 0)),
        _apiException(
          'O SKU é obrigatório.\nO nome do produto é obrigatório.',
          status: 400,
        ),
      );
    });

    test('400 de regra de negócio usa o campo message', () async {
      final servidor = _ServidorFalso(status: 400, corpo: {
        'timestamp': '2026-06-15T10:00:00',
        'message': 'Estoque insuficiente para o produto: Mouse',
        'details': 'uri=/itens-pedido',
      });
      final repo =
          ItemPedidoRepository(ItemPedidoService(servidor.criarApiClient()));

      await expectLater(
        repo.adicionar(const ItemPedido(quantidade: 99, pedidoId: 7, produtoId: 1)),
        _apiException('Estoque insuficiente para o produto: Mouse', status: 400),
      );
    });

    test('404 usa a mensagem da API', () async {
      final servidor = _ServidorFalso(status: 404, corpo: {
        'message': 'Pedido não encontrado com o ID: 99',
        'details': 'uri=/pedidos/99',
      });
      final repo = PedidoRepository(PedidoService(servidor.criarApiClient()));

      await expectLater(
        repo.buscarPorId(99),
        _apiException('Pedido não encontrado com o ID: 99', status: 404),
      );
    });

    test('500 com corpo que não é JSON usa a mensagem padrão', () async {
      final servidor =
          _ServidorFalso(status: 500, corpoBruto: '<html>erro</html>');
      final repo = ProdutoRepository(ProdutoService(servidor.criarApiClient()));

      await expectLater(
        repo.listar(),
        _apiException('Erro interno no servidor. Tente novamente.', status: 500),
      );
    });

    test('timeout vira mensagem amigável', () async {
      final repo = ProdutoRepository(
        ProdutoService(_clienteComFalha(TimeoutException('lento'))),
      );

      await expectLater(
        repo.listar(),
        _apiException(
            'O servidor demorou demais para responder. Tente novamente.'),
      );
    });

    test('falta de conexão vira mensagem amigável', () async {
      final repo = ProdutoRepository(
        ProdutoService(_clienteComFalha(http.ClientException('recusada'))),
      );

      await expectLater(
        repo.listar(),
        _apiException(
            'Não foi possível conectar ao servidor. Verifique sua conexão.'),
      );
    });
  });
}
