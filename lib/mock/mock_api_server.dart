import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../services/api_client.dart';

/// Servidor FALSO da API, em memória, para testar o app sem backend.
///
/// Ele entra no lugar da rede: [criarApiClient] devolve um `ApiClient` cujo
/// `http.Client` é um `MockClient`. Assim todo o resto do app (services,
/// repositories, ViewModels e Views) roda exatamente como rodaria com a API
/// real, inclusive a leitura de erros no formato `ExceptionResponse`.
///
/// Regras reproduzidas da API Java (mesmas mensagens):
///  - estoque baixa ao adicionar item ("Estoque insuficiente para o produto: X"),
///    e volta ao remover item;
///  - SKU e CPF duplicados (400); CNPJ duplicado e exclusão de registro em uso (409);
///  - pagamento só em pedido ABERTO e com valor igual ao total;
///  - cancelar só pedido ABERTO, e a quantidade dos itens volta ao estoque;
///  - lote de estoque não pode ser apagado se o saldo ficaria negativo;
///  - respostas com os mesmos campos dos DTOs (o produto NÃO devolve sku/unidade).
///
/// Os dados vivem só na memória: fechar o app (ou fazer hot restart) volta ao
/// estado inicial.
class MockApiServer {
  MockApiServer({this.latencia = const Duration(milliseconds: 250)}) {
    _semear();
  }

  /// Atraso simulado de cada resposta (para os indicadores de carregamento aparecerem).
  final Duration latencia;

  /// `ApiClient` que conversa com este servidor em vez da rede.
  ApiClient criarApiClient() => ApiClient(client: MockClient(_tratar));

  // ---------------------------------------------------------------- tabelas

  final List<_Categoria> _categorias = [];
  final List<_Fornecedor> _fornecedores = [];
  final List<_Cliente> _clientes = [];
  final List<_Produto> _produtos = [];
  final List<_Lote> _lotes = [];
  final List<_Pedido> _pedidos = [];
  final List<_Item> _itens = [];
  final List<_Pagamento> _pagamentos = [];
  final Map<String, int> _sequencias = {};

  int _proximo(String tabela) =>
      _sequencias.update(tabela, (valor) => valor + 1, ifAbsent: () => 1);

  /// Dados iniciais para já ter o que testar.
  void _semear() {
    final perifericos = _Categoria(_proximo('categoria'), 'Periféricos');
    final acessorios = _Categoria(_proximo('categoria'), 'Acessórios');
    final informatica = _Categoria(_proximo('categoria'), 'Informática');
    _categorias.addAll([perifericos, acessorios, informatica]);

    final tech = _Fornecedor(
      _proximo('fornecedor'),
      '12345678000199',
      'Tech Distribuidora',
      'vendas@tech.com',
    );
    final global = _Fornecedor(
      _proximo('fornecedor'),
      '98765432000155',
      'Global Suprimentos',
      '(62) 99999-0000',
    );
    _fornecedores.addAll([tech, global]);

    final ana = _Cliente(
      _proximo('cliente'),
      '12345678909',
      'Rua das Flores, 100 - Silvânia/GO',
    );
    final bruno = _Cliente(
      _proximo('cliente'),
      '98765432100',
      'Av. Brasil, 2500 - Goiânia/GO',
    );
    _clientes.addAll([ana, bruno]);

    // Saldos variados: normal, baixo (< 5) e zerado.
    final mouse = _Produto(
      id: _proximo('produto'),
      sku: 'MOUSE-001',
      nome: 'Mouse',
      precoCent: 5000,
      unidade: 'UN',
      qtd: 10,
      categoriaId: perifericos.id,
    );
    final teclado = _Produto(
      id: _proximo('produto'),
      sku: 'TECL-001',
      nome: 'Teclado',
      precoCent: 12000,
      unidade: 'UN',
      qtd: 3,
      categoriaId: perifericos.id,
    );
    final monitor = _Produto(
      id: _proximo('produto'),
      sku: 'MON-001',
      nome: 'Monitor',
      precoCent: 80000,
      unidade: 'UN',
      qtd: 0,
      categoriaId: perifericos.id,
    );
    final cabo = _Produto(
      id: _proximo('produto'),
      sku: 'HDMI-001',
      nome: 'Cabo HDMI',
      precoCent: 2590,
      unidade: 'UN',
      qtd: 38,
      categoriaId: acessorios.id,
    );
    final webcam = _Produto(
      id: _proximo('produto'),
      sku: 'WEB-001',
      nome: 'Webcam',
      precoCent: 19990,
      unidade: 'UN',
      qtd: 4,
      categoriaId: perifericos.id,
    );
    _produtos.addAll([mouse, teclado, monitor, cabo, webcam]);

    _lotes.addAll([
      _Lote(
        _proximo('lote'),
        10,
        5,
        'Prateleira A1',
        'NF-0001',
        DateTime.now(),
        mouse.id,
        tech.id,
      ),
      _Lote(
        _proximo('lote'),
        3,
        5,
        'Prateleira A2',
        'NF-0002',
        DateTime.now(),
        teclado.id,
        tech.id,
      ),
      _Lote(
        _proximo('lote'),
        40,
        10,
        'Prateleira C1',
        'NF-0003',
        DateTime.now(),
        cabo.id,
        global.id,
      ),
      _Lote(
        _proximo('lote'),
        5,
        3,
        'Prateleira A3',
        'NF-0004',
        DateTime.now(),
        webcam.id,
        global.id,
      ),
    ]);

    // Pedido PAGO (2 cabos), ABERTO (1 webcam) e CANCELADO.
    final pago = _Pedido(
      _proximo('pedido'),
      DateTime.now().subtract(const Duration(days: 2)),
      'PAGO',
      2 * cabo.precoCent,
      ana.id,
    );
    _pedidos.add(pago);
    _itens.add(
      _Item(
        id: _proximo('item'),
        qtd: 2,
        precoCent: cabo.precoCent,
        pedidoId: pago.id,
        produtoId: cabo.id,
      ),
    );
    _pagamentos.add(
      _Pagamento(
        _proximo('pagamento'),
        'PIX',
        pago.data,
        'CONFIRMADO',
        pago.totalCent,
        pago.id,
      ),
    );

    final aberto = _Pedido(
      _proximo('pedido'),
      DateTime.now().subtract(const Duration(days: 1)),
      'ABERTO',
      webcam.precoCent,
      bruno.id,
    );
    _pedidos.add(aberto);
    _itens.add(
      _Item(
        id: _proximo('item'),
        qtd: 1,
        precoCent: webcam.precoCent,
        pedidoId: aberto.id,
        produtoId: webcam.id,
      ),
    );

    _pedidos.add(
      _Pedido(
        _proximo('pedido'),
        DateTime.now().subtract(const Duration(days: 3)),
        'CANCELADO',
        0,
        ana.id,
      ),
    );
  }

  // ------------------------------------------------------- entrada/roteamento

  Future<http.Response> _tratar(http.Request req) async {
    await Future<void>.delayed(latencia);
    try {
      return _rotear(req);
    } on _ErroApi catch (e) {
      return _resposta(e.status, {
        'timestamp': DateTime.now().toIso8601String(),
        'message': e.mensagem,
        'details': e.detalhes ?? 'uri=${req.url.path}',
      });
    } catch (_) {
      return _resposta(500, {
        'timestamp': DateTime.now().toIso8601String(),
        'message': 'Ocorreu um erro interno no servidor.',
        'details': 'uri=${req.url.path}',
      });
    }
  }

  http.Response _rotear(http.Request req) {
    final metodo = req.method.toUpperCase();
    final seg = req.url.pathSegments.where((s) => s.isNotEmpty).toList();
    if (seg.isEmpty) throw _ErroApi(404, 'Rota não encontrada.');

    final id = seg.length > 1 ? int.tryParse(seg[1]) : null;
    final sub = seg.length > 2 ? seg[2] : null;
    final corpo = (metodo == 'POST' || metodo == 'PUT') ? _lerCorpo(req) : null;

    switch (seg[0]) {
      case 'categorias':
        return _categoriasRota(metodo, id, corpo);
      case 'fornecedores':
        return _fornecedoresRota(metodo, id, corpo);
      case 'clientes':
        return _clientesRota(metodo, id, corpo);
      case 'produtos':
        return _produtosRota(metodo, id, sub, req.url.queryParameters, corpo);
      case 'estoques':
        return _estoquesRota(metodo, id, corpo);
      case 'pedidos':
        return _pedidosRota(metodo, id, sub, corpo);
      case 'itens-pedido':
        return _itensRota(metodo, id, corpo);
      case 'pagamentos':
        return _pagamentosRota(metodo, id, corpo);
    }
    throw _ErroApi(
      404,
      'Rota não suportada no modo demonstração: ${req.url.path}',
    );
  }

  Map<String, dynamic> _lerCorpo(http.Request req) {
    if (req.body.trim().isEmpty) throw _corpoInvalido();
    try {
      final dados = jsonDecode(req.body);
      if (dados is Map) return Map<String, dynamic>.from(dados);
    } on FormatException {
      // cai no erro abaixo
    }
    throw _corpoInvalido();
  }

  // ----------------------------------------------------------- categorias

  http.Response _categoriasRota(String m, int? id, Map<String, dynamic>? b) {
    if (m == 'GET' && id == null) {
      return _ok(_categorias.map(_categoriaJson).toList());
    }
    if (m == 'GET' && id != null) return _ok(_categoriaJson(_categoria(id)));
    if (m == 'POST' && id == null) {
      _validarCategoria(b);
      final c = _Categoria(_proximo('categoria'), _txt(b, 'nome')!.trim());
      _categorias.add(c);
      return _criado(_categoriaJson(c));
    }
    if (m == 'PUT' && id != null) {
      final c = _categoria(id);
      _validarCategoria(b);
      c.nome = _txt(b, 'nome')!.trim();
      return _ok(_categoriaJson(c));
    }
    if (m == 'DELETE' && id != null) {
      final c = _categoria(id);
      if (_produtos.any((p) => p.categoriaId == c.id)) throw _conflito();
      _categorias.remove(c);
      return _semConteudo();
    }
    throw _naoSuportado(m);
  }

  void _validarCategoria(Map<String, dynamic>? b) {
    final erros = <String>[];
    final nome = _txt(b, 'nome')?.trim();
    if (nome == null || nome.isEmpty) {
      erros.add('nome: O nome da categoria é obrigatório.');
    } else if (nome.length < 2 || nome.length > 100) {
      erros.add('nome: O nome da categoria deve ter entre 2 e 100 caracteres.');
    }
    _lancarSeHouver(erros);
  }

  // --------------------------------------------------------- fornecedores

  http.Response _fornecedoresRota(String m, int? id, Map<String, dynamic>? b) {
    if (m == 'GET' && id == null) {
      return _ok(_fornecedores.map(_fornecedorJson).toList());
    }
    if (m == 'GET' && id != null) return _ok(_fornecedorJson(_fornecedor(id)));
    if (m == 'POST' && id == null) {
      _validarFornecedor(b);
      final cnpj = _txt(b, 'cnpj')!;
      if (_fornecedores.any((f) => f.cnpj == cnpj))
        throw _conflito(); // coluna unique
      final f = _Fornecedor(
        _proximo('fornecedor'),
        cnpj,
        _txt(b, 'razaoSocial')!.trim(),
        _txt(b, 'contatoVendedor')!.trim(),
      );
      _fornecedores.add(f);
      return _criado(_fornecedorJson(f));
    }
    if (m == 'PUT' && id != null) {
      final f = _fornecedor(id);
      _validarFornecedor(b);
      final cnpj = _txt(b, 'cnpj')!;
      if (_fornecedores.any((o) => o.id != f.id && o.cnpj == cnpj)) {
        throw _conflito();
      }
      f.cnpj = cnpj;
      f.razaoSocial = _txt(b, 'razaoSocial')!.trim();
      f.contato = _txt(b, 'contatoVendedor')!.trim();
      return _ok(_fornecedorJson(f));
    }
    if (m == 'DELETE' && id != null) {
      final f = _fornecedor(id);
      if (_lotes.any((l) => l.fornecedorId == f.id)) throw _conflito();
      _fornecedores.remove(f);
      return _semConteudo();
    }
    throw _naoSuportado(m);
  }

  void _validarFornecedor(Map<String, dynamic>? b) {
    final erros = <String>[];
    final cnpj = _txt(b, 'cnpj');
    if (cnpj == null || cnpj.trim().isEmpty) {
      erros.add('cnpj: O CNPJ é obrigatório.');
    } else if (!RegExp(r'^\d{14}$').hasMatch(cnpj)) {
      erros.add('cnpj: O CNPJ deve conter exatamente 14 dígitos numéricos.');
    }
    if ((_txt(b, 'razaoSocial') ?? '').trim().isEmpty) {
      erros.add('razaoSocial: A razão social é obrigatória.');
    }
    if ((_txt(b, 'contatoVendedor') ?? '').trim().isEmpty) {
      erros.add('contatoVendedor: O contacto do vendedor é obrigatório.');
    }
    _lancarSeHouver(erros);
  }

  // -------------------------------------------------------------- clientes

  http.Response _clientesRota(String m, int? id, Map<String, dynamic>? b) {
    if (m == 'GET' && id == null)
      return _ok(_clientes.map(_clienteJson).toList());
    if (m == 'GET' && id != null) return _ok(_clienteJson(_cliente(id)));
    if (m == 'POST' && id == null) {
      _validarCliente(b);
      final cpf = _txt(b, 'cpf')!;
      if (_clientes.any((c) => c.cpf == cpf)) {
        throw _ErroApi(400, 'O CPF informado já está cadastrado.');
      }
      final c = _Cliente(
        _proximo('cliente'),
        cpf,
        _txt(b, 'enderecoCompleto')!.trim(),
      );
      _clientes.add(c);
      return _criado(_clienteJson(c));
    }
    if (m == 'PUT' && id != null) {
      final c = _cliente(id);
      _validarCliente(b);
      final cpf = _txt(b, 'cpf')!;
      if (_clientes.any((o) => o.id != c.id && o.cpf == cpf)) {
        throw _ErroApi(
          400,
          'O CPF informado já está sendo utilizado por outro cliente.',
        );
      }
      c.cpf = cpf;
      c.endereco = _txt(b, 'enderecoCompleto')!.trim();
      return _ok(_clienteJson(c));
    }
    if (m == 'DELETE' && id != null) {
      final c = _cliente(id);
      if (_pedidos.any((p) => p.clienteId == c.id)) throw _conflito();
      _clientes.remove(c);
      return _semConteudo();
    }
    throw _naoSuportado(m);
  }

  void _validarCliente(Map<String, dynamic>? b) {
    final erros = <String>[];
    final cpf = _txt(b, 'cpf');
    if (cpf == null || cpf.trim().isEmpty) {
      erros.add('cpf: O CPF é obrigatório.');
    } else if (!RegExp(r'^\d{11}$').hasMatch(cpf)) {
      erros.add('cpf: O CPF deve conter exatamente 11 dígitos numéricos.');
    }
    if ((_txt(b, 'enderecoCompleto') ?? '').trim().isEmpty) {
      erros.add('enderecoCompleto: O endereço completo é obrigatório.');
    }
    _lancarSeHouver(erros);
  }

  // -------------------------------------------------------------- produtos

  http.Response _produtosRota(
      String m,
      int? id,
      String? sub,
      Map<String, String> query,
      Map<String, dynamic>? b,
      ) {
    if (m == 'GET' && id == null)
      return _ok(_produtos.map(_produtoJson).toList());
    if (m == 'GET' && id != null) return _ok(_produtoJson(_produto(id)));
    if (m == 'POST' && id == null) {
      _validarProduto(b);
      final sku = _txt(b, 'sku')!.trim();
      if (_produtos.any((p) => p.sku == sku)) {
        throw _ErroApi(
          400,
          'O SKU informado já está cadastrado em outro produto.',
        );
      }
      final categoriaId = _num(b, 'categoriaId')!.toInt();
      _categoria(categoriaId); // 404 se não existir
      final p = _Produto(
        id: _proximo('produto'),
        sku: sku,
        nome: _txt(b, 'nome')!.trim(),
        precoCent: _centavos(_num(b, 'precoVenda')!),
        unidade: _txt(b, 'unidadeMedida')!.trim(),
        qtd: _num(b, 'quantidadeEstoque')!.toInt(),
        categoriaId: categoriaId,
      );
      _produtos.add(p);
      return _criado(_produtoJson(p));
    }
    if (m == 'PUT' && id != null) {
      final p = _produto(id);
      _validarProduto(b);
      final sku = _txt(b, 'sku')!.trim();
      if (_produtos.any((o) => o.id != p.id && o.sku == sku)) {
        throw _ErroApi(
          400,
          'O SKU informado já está sendo utilizado por outro produto.',
        );
      }
      final categoriaId = _num(b, 'categoriaId')!.toInt();
      _categoria(categoriaId);
      p.sku = sku;
      p.nome = _txt(b, 'nome')!.trim();
      p.precoCent = _centavos(_num(b, 'precoVenda')!);
      p.unidade = _txt(b, 'unidadeMedida')!.trim();
      p.qtd = _num(b, 'quantidadeEstoque')!.toInt();
      p.categoriaId = categoriaId;
      return _ok(_produtoJson(p));
    }
    if (m == 'PATCH' && id != null && sub == 'preco') {
      final p = _produto(id);
      final novo = double.tryParse(query['novoPreco'] ?? '');
      if (novo == null) throw _ErroApi(400, 'Parâmetro novoPreco inválido.');
      if (novo < 0)
        throw _ErroApi(400, 'O preço de venda não pode ser negativo.');
      p.precoCent = _centavos(novo);
      return _ok(_produtoJson(p));
    }
    if (m == 'DELETE' && id != null) {
      final p = _produto(id);
      final emUso =
          _itens.any((i) => i.produtoId == p.id) ||
              _lotes.any((l) => l.produtoId == p.id);
      if (emUso) throw _conflito();
      _produtos.remove(p);
      return _semConteudo();
    }
    throw _naoSuportado(m);
  }

  void _validarProduto(Map<String, dynamic>? b) {
    final erros = <String>[];
    final sku = _txt(b, 'sku');
    if (sku == null || sku.trim().isEmpty) {
      erros.add('sku: O SKU é obrigatório.');
    } else if (sku.trim().length > 20) {
      erros.add('sku: O SKU deve ter no máximo 20 caracteres.');
    }
    if ((_txt(b, 'nome') ?? '').trim().isEmpty) {
      erros.add('nome: O nome do produto é obrigatório.');
    }
    final preco = _num(b, 'precoVenda');
    if (preco == null) {
      erros.add('precoVenda: O preço de venda é obrigatório.');
    } else if (preco < 0) {
      erros.add('precoVenda: O preço de venda não pode ser negativo.');
    }
    if ((_txt(b, 'unidadeMedida') ?? '').trim().isEmpty) {
      erros.add('unidadeMedida: A unidade de medida é obrigatória.');
    }
    final qtd = _num(b, 'quantidadeEstoque');
    if (qtd == null) {
      erros.add('quantidadeEstoque: A quantidade em estoque é obrigatória.');
    } else if (qtd < 0) {
      erros.add(
        'quantidadeEstoque: A quantidade em estoque não pode ser negativa.',
      );
    }
    if (_num(b, 'categoriaId') == null) {
      erros.add('categoriaId: O ID da categoria é obrigatório.');
    }
    _lancarSeHouver(erros);
  }

  // -------------------------------------------------------------- estoques

  http.Response _estoquesRota(String m, int? id, Map<String, dynamic>? b) {
    if (m == 'GET' && id == null) return _ok(_lotes.map(_loteJson).toList());
    if (m == 'GET' && id != null) return _ok(_loteJson(_lote(id)));
    if (m == 'POST' && id == null) {
      _validarLote(b);
      final produto = _produto(_num(b, 'produtoId')!.toInt());
      final fornecedor = _fornecedor(_num(b, 'fornecedorId')!.toInt());
      final qtd = _num(b, 'quantidadeAtual')!.toInt();
      // Como na API: uma entrada precisa ter pelo menos 1 unidade.
      if (qtd <= 0) throw _ErroApi(400, 'Quantidade deve ser maior que zero.');
      produto.qtd += qtd; // a entrada soma ao saldo global do produto
      final lote = _Lote(
        _proximo('lote'),
        qtd,
        _num(b, 'quantidadeMinima')!.toInt(),
        _txt(b, 'localizacao')!.trim(),
        _txt(b, 'notaFiscal')!.trim(),
        DateTime.now(),
        produto.id,
        fornecedor.id,
      );
      _lotes.add(lote);
      return _criado(_loteJson(lote));
    }
    if (m == 'PUT' && id != null) {
      final lote = _lote(id, antigo: true);
      _validarLote(b);
      final produto = _produto(_num(b, 'produtoId')!.toInt());
      final novaQtd = _num(b, 'quantidadeAtual')!.toInt();
      final diferenca = novaQtd - lote.qtd;
      lote.qtd = novaQtd;
      lote.min = _num(b, 'quantidadeMinima')!.toInt();
      lote.localizacao = _txt(b, 'localizacao')!.trim();
      lote.notaFiscal = _txt(b, 'notaFiscal')!.trim();
      lote.produtoId = produto.id;
      produto.qtd += diferenca; // o saldo do produto muda pela diferença
      return _ok(_loteJson(lote));
    }
    if (m == 'DELETE' && id != null) {
      final lote = _lote(id, antigo: true);
      final produto = _produto(lote.produtoId);
      final novoSaldo = produto.qtd - lote.qtd;
      if (novoSaldo < 0) {
        throw _ErroApi(
          400,
          'Não é possível apagar este lote pois o stock global do produto ficaria negativo.',
        );
      }
      produto.qtd = novoSaldo;
      _lotes.remove(lote);
      return _semConteudo();
    }
    throw _naoSuportado(m);
  }

  void _validarLote(Map<String, dynamic>? b) {
    final erros = <String>[];
    final atual = _num(b, 'quantidadeAtual');
    if (atual == null) {
      erros.add('quantidadeAtual: A quantidade atual é obrigatória.');
    } else if (atual < 0) {
      erros.add('quantidadeAtual: A quantidade atual não pode ser negativa.');
    }
    final minima = _num(b, 'quantidadeMinima');
    if (minima == null) {
      erros.add('quantidadeMinima: A quantidade mínima é obrigatória.');
    } else if (minima < 0) {
      erros.add('quantidadeMinima: A quantidade mínima não pode ser negativa.');
    }
    if ((_txt(b, 'localizacao') ?? '').trim().isEmpty) {
      erros.add('localizacao: A localização do stock é obrigatória.');
    }
    if (_num(b, 'produtoId') == null) {
      erros.add('produtoId: O ID do produto associado é obrigatório.');
    }
    if (_num(b, 'fornecedorId') == null) {
      erros.add('fornecedorId: O ID do fornecedor é obrigatório.');
    }
    if ((_txt(b, 'notaFiscal') ?? '').trim().isEmpty) {
      erros.add('notaFiscal: A Nota Fiscal é obrigatória.');
    }
    _lancarSeHouver(erros);
  }

  // --------------------------------------------------------------- pedidos

  http.Response _pedidosRota(
      String m,
      int? id,
      String? sub,
      Map<String, dynamic>? b,
      ) {
    if (m == 'GET' && id == null)
      return _ok(_pedidos.map(_pedidoJson).toList());
    if (m == 'GET' && id != null) return _ok(_pedidoJson(_pedido(id)));
    if (m == 'POST' && id == null) {
      _validarPedido(b);
      final cliente = _cliente(_num(b, 'clienteId')!.toInt());
      final p = _Pedido(
        _proximo('pedido'),
        DateTime.tryParse(_txt(b, 'dataPedido')!) ?? DateTime.now(),
        'ABERTO', // todo pedido novo nasce ABERTO e com total 0
        0,
        cliente.id,
      );
      _pedidos.add(p);
      return _criado(_pedidoJson(p));
    }
    if (m == 'PUT' && id != null) {
      final p = _pedido(id);
      _validarPedido(b);
      final cliente = _cliente(_num(b, 'clienteId')!.toInt());
      p.data = DateTime.tryParse(_txt(b, 'dataPedido')!) ?? p.data;
      p.clienteId = cliente.id;
      return _ok(_pedidoJson(p));
    }
    if (m == 'PATCH' && id != null && sub == 'cancelar') {
      final p = _pedido(id);
      if (p.status != 'ABERTO') {
        throw _ErroApi(400, 'Apenas pedidos ABERTOs podem ser cancelados.');
      }
      // Como na API: a quantidade reservada por cada item volta ao produto.
      for (final item in _itens.where((i) => i.pedidoId == p.id)) {
        _produto(item.produtoId).qtd += item.qtd;
      }
      p.status = 'CANCELADO';
      return _ok(_pedidoJson(p));
    }
    if (m == 'DELETE' && id != null) {
      final p = _pedido(id);
      if (_pagamentos.any((pg) => pg.pedidoId == p.id)) throw _conflito();
      _itens.removeWhere(
            (i) => i.pedidoId == p.id,
      ); // cascade ALL (sem devolver estoque)
      _pedidos.remove(p);
      return _semConteudo();
    }
    throw _naoSuportado(m);
  }

  void _validarPedido(Map<String, dynamic>? b) {
    final erros = <String>[];
    if (_txt(b, 'dataPedido') == null) {
      erros.add('dataPedido: A data do pedido é obrigatória.');
    }
    if (_num(b, 'clienteId') == null) {
      erros.add('clienteId: O ID do cliente é obrigatório.');
    }
    _lancarSeHouver(erros);
  }

  // ----------------------------------------------------------------- itens

  http.Response _itensRota(String m, int? id, Map<String, dynamic>? b) {
    if (m == 'GET' && id == null) return _ok(_itens.map(_itemJson).toList());
    if (m == 'GET' && id != null) return _ok(_itemJson(_item(id)));
    if (m == 'POST' && id == null) {
      _validarItem(b);
      final pedido = _pedido(_num(b, 'pedidoId')!.toInt());
      final produto = _produto(_num(b, 'produtoId')!.toInt());
      final qtd = _num(b, 'quantidade')!.toInt();

      // Baixa o estoque; sem saldo -> 400 "Estoque insuficiente para o produto: X".
      _baixarEstoque(produto, qtd);

      // Mesmo produto no mesmo pedido: soma a quantidade ao item existente.
      final existente = _itens
          .where((i) => i.pedidoId == pedido.id && i.produtoId == produto.id)
          .firstOrNull;
      if (existente != null) {
        existente.qtd += qtd;
        pedido.totalCent += existente.precoCent * qtd;
        return _criado(_itemJson(existente));
      }

      // Item novo: guarda o preço do produto no momento da compra.
      final item = _Item(
        id: _proximo('item'),
        qtd: qtd,
        precoCent: produto.precoCent,
        pedidoId: pedido.id,
        produtoId: produto.id,
      );
      _itens.add(item);
      pedido.totalCent += item.precoCent * qtd;
      return _criado(_itemJson(item));
    }
    if (m == 'DELETE' && id != null) {
      final item = _item(id);
      final produto = _produto(item.produtoId);
      final pedido = _pedido(item.pedidoId);
      produto.qtd += item.qtd; // devolve ao estoque
      pedido.totalCent -= item.precoCent * item.qtd;
      _itens.remove(item);
      return _semConteudo();
    }
    throw _naoSuportado(m);
  }

  void _validarItem(Map<String, dynamic>? b) {
    final erros = <String>[];
    final qtd = _num(b, 'quantidade');
    if (qtd == null) {
      erros.add('quantidade: A quantidade é obrigatória.');
    } else if (qtd <= 0) {
      erros.add('quantidade: A quantidade deve ser maior do que zero.');
    }
    if (_num(b, 'pedidoId') == null) {
      erros.add('pedidoId: O ID do pedido é obrigatório.');
    }
    if (_num(b, 'produtoId') == null) {
      erros.add('produtoId: O ID do produto é obrigatório.');
    }
    _lancarSeHouver(erros);
  }

  void _baixarEstoque(_Produto produto, int qtd) {
    if (qtd <= 0) throw _ErroApi(400, 'Quantidade deve ser maior que zero.');
    if (produto.qtd < qtd) {
      throw _ErroApi(
        400,
        'Estoque insuficiente para o produto: ${produto.nome}',
      );
    }
    produto.qtd -= qtd;
  }

  // ------------------------------------------------------------ pagamentos

  static const List<String> _metodos = [
    'PIX',
    'CARTAO_CREDITO',
    'CARTAO_DEBITO',
    'BOLETO',
  ];

  http.Response _pagamentosRota(String m, int? id, Map<String, dynamic>? b) {
    if (m == 'GET' && id == null)
      return _ok(_pagamentos.map(_pagamentoJson).toList());
    if (m == 'GET' && id != null) return _ok(_pagamentoJson(_pagamento(id)));
    if (m == 'POST' && id == null) {
      _validarPagamento(b);
      final metodo = _txt(b, 'metodoPagamento')!;
      // Valor fora do enum Java -> a API responde "corpo malformado" (400).
      if (!_metodos.contains(metodo)) throw _corpoInvalido();

      final pedido = _pedido(_num(b, 'pedidoId')!.toInt());
      if (pedido.status != 'ABERTO') {
        throw _ErroApi(
          400,
          'Só é possível efetuar o pagamento de um pedido com status ABERTO.',
        );
      }
      final valor = _num(b, 'valorPago')!;
      if (_centavos(valor) != pedido.totalCent) {
        throw _ErroApi(
          400,
          'O valor pago ($valor) diverge do valor total do pedido '
              '(${(pedido.totalCent / 100).toStringAsFixed(2)}).',
        );
      }
      final pagamento = _Pagamento(
        _proximo('pagamento'),
        metodo,
        DateTime.tryParse(_txt(b, 'dataConfirmacao')!) ?? DateTime.now(),
        'CONFIRMADO',
        pedido.totalCent,
        pedido.id,
      );
      _pagamentos.add(pagamento);
      pedido.status = 'PAGO';
      return _criado(_pagamentoJson(pagamento));
    }
    if (m == 'DELETE' && id != null) {
      _pagamentos.remove(_pagamento(id));
      return _semConteudo();
    }
    throw _naoSuportado(m);
  }

  void _validarPagamento(Map<String, dynamic>? b) {
    final erros = <String>[];
    if (_num(b, 'pedidoId') == null) {
      erros.add('pedidoId: O ID do pedido é obrigatório.');
    }
    final valor = _num(b, 'valorPago');
    if (valor == null) {
      erros.add('valorPago: O valor pago é obrigatório.');
    } else if (valor <= 0) {
      erros.add('valorPago: O valor deve ser maior que zero.');
    }
    if (_txt(b, 'metodoPagamento') == null) {
      erros.add('metodoPagamento: O método de pagamento é obrigatório.');
    }
    if (_txt(b, 'dataConfirmacao') == null) {
      erros.add('dataConfirmacao: A data de confirmação é obrigatória.');
    }
    _lancarSeHouver(erros);
  }

  // ------------------------------------------------------- busca por id (404)

  _Categoria _categoria(int id) => _categorias.firstWhere(
        (c) => c.id == id,
    orElse: () => throw _ErroApi(404, 'Categoria não encontrada com o ID: $id'),
  );

  _Fornecedor _fornecedor(int id) => _fornecedores.firstWhere(
        (f) => f.id == id,
    orElse: () =>
    throw _ErroApi(404, 'Fornecedor não encontrado com o ID: $id'),
  );

  _Cliente _cliente(int id) => _clientes.firstWhere(
        (c) => c.id == id,
    orElse: () => throw _ErroApi(404, 'Cliente não encontrado com o ID: $id'),
  );

  _Produto _produto(int id) => _produtos.firstWhere(
        (p) => p.id == id,
    orElse: () => throw _ErroApi(404, 'Produto não encontrado com o ID: $id'),
  );

  _Lote _lote(int id, {bool antigo = false}) => _lotes.firstWhere(
        (l) => l.id == id,
    orElse: () => throw _ErroApi(
      404,
      antigo
          ? 'Registo de stock não encontrado com o ID: $id'
          : 'Estoque não encontrado com o ID: $id',
    ),
  );

  _Pedido _pedido(int id) => _pedidos.firstWhere(
        (p) => p.id == id,
    orElse: () => throw _ErroApi(404, 'Pedido não encontrado com o ID: $id'),
  );

  _Item _item(int id) => _itens.firstWhere(
        (i) => i.id == id,
    orElse: () =>
    throw _ErroApi(404, 'ItemPedido não encontrado com o ID: $id'),
  );

  _Pagamento _pagamento(int id) => _pagamentos.firstWhere(
        (p) => p.id == id,
    orElse: () => throw _ErroApi(404, 'Pagamento não encontrado com o ID: $id'),
  );

  // ------------------------------------------- entidade -> JSON (formato dos DTOs)

  Map<String, dynamic> _categoriaJson(_Categoria c) => {
    'id': c.id,
    'nome': c.nome,
  };

  Map<String, dynamic> _fornecedorJson(_Fornecedor f) => {
    'id': f.id,
    'cnpj': f.cnpj,
    'razaoSocial': f.razaoSocial,
    'contatoVendedor': f.contato,
  };

  Map<String, dynamic> _clienteJson(_Cliente c) => {
    'id': c.id,
    'cpf': c.cpf,
    'enderecoCompleto': c.endereco,
  };

  /// ProdutoResponseDTO: id, nome, preco, quantidade, categoria (sem sku/unidade).
  Map<String, dynamic> _produtoJson(_Produto p) => {
    'id': p.id,
    'nome': p.nome,
    'preco': p.precoCent / 100,
    'quantidade': p.qtd,
    'categoria': _categoriaJson(_categoria(p.categoriaId)),
  };

  /// EstoqueResponseDTO: id, quantidadeAtual, quantidadeMinima, localizacao, produto.
  Map<String, dynamic> _loteJson(_Lote l) => {
    'id': l.id,
    'quantidadeAtual': l.qtd,
    'quantidadeMinima': l.min,
    'localizacao': l.localizacao,
    'produto': _produtoJson(_produto(l.produtoId)),
  };

  Map<String, dynamic> _itemJson(_Item i) => {
    'id': i.id,
    'quantidade': i.qtd,
    'precoUnitario': i.precoCent / 100,
    'pedidoId': i.pedidoId,
    'produtoId': i.produtoId,
  };

  Map<String, dynamic> _pedidoJson(_Pedido p) => {
    'idPedido': p.id,
    'dataPedido': _dataApi(p.data),
    'status': p.status,
    'valorTotal': p.totalCent / 100,
    'cliente': _clienteJson(_cliente(p.clienteId)),
    'itens': _itens.where((i) => i.pedidoId == p.id).map(_itemJson).toList(),
  };

  Map<String, dynamic> _pagamentoJson(_Pagamento p) => {
    'idPagamento': p.id,
    'metodoPagamento': p.metodo,
    'dataConfirmacao': _dataApi(p.data),
    'statusPagamento': p.status,
    'valorPago': p.valorCent / 100,
    'pedidoId': p.pedidoId,
  };

  // --------------------------------------------------------------- utilitários

  String _dataApi(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';

  /// Valores em dinheiro ficam em centavos (inteiros) para não acumular erro de ponto flutuante.
  int _centavos(num valor) => (valor * 100).round();

  String? _txt(Map<String, dynamic>? b, String campo) {
    final v = b?[campo];
    return v is String ? v : null;
  }

  num? _num(Map<String, dynamic>? b, String campo) {
    final v = b?[campo];
    return v is num ? v : null;
  }

  void _lancarSeHouver(List<String> erros) {
    if (erros.isEmpty) return;
    throw _ErroApi(
      400,
      'Erro de validação: ${erros.length} campo(s) inválido(s)',
      detalhes: erros.join('\n'),
    );
  }

  _ErroApi _corpoInvalido() => _ErroApi(
    400,
    'Corpo da requisição malformado ou tipo de dado inválido. Verifique a sintaxe do seu JSON.',
  );

  _ErroApi _conflito() => _ErroApi(
    409,
    'Conflito de integridade de dados. Esta tentando apagar ou modificar um registo que está vinculado a outro no sistema.',
  );

  _ErroApi _naoSuportado(String metodo) =>
      _ErroApi(404, 'Operação $metodo não suportada no modo demonstração.');

  http.Response _resposta(int status, Object? json) => http.Response.bytes(
    utf8.encode(jsonEncode(json)),
    status,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );

  http.Response _ok(Object? json) => _resposta(200, json);

  http.Response _criado(Object? json) => _resposta(201, json);

  http.Response _semConteudo() => http.Response.bytes(const <int>[], 204);
}

// ============================================================ entidades em memória

class _ErroApi implements Exception {
  _ErroApi(this.status, this.mensagem, {this.detalhes});

  final int status;
  final String mensagem;
  final String? detalhes;
}

class _Categoria {
  _Categoria(this.id, this.nome);

  final int id;
  String nome;
}

class _Fornecedor {
  _Fornecedor(this.id, this.cnpj, this.razaoSocial, this.contato);

  final int id;
  String cnpj;
  String razaoSocial;
  String contato;
}

class _Cliente {
  _Cliente(this.id, this.cpf, this.endereco);

  final int id;
  String cpf;
  String endereco;
}

class _Produto {
  _Produto({
    required this.id,
    required this.sku,
    required this.nome,
    required this.precoCent,
    required this.unidade,
    required this.qtd,
    required this.categoriaId,
  });

  final int id;
  String sku;
  String nome;
  int precoCent;
  String unidade;
  int qtd;
  int categoriaId;
}

class _Lote {
  _Lote(
      this.id,
      this.qtd,
      this.min,
      this.localizacao,
      this.notaFiscal,
      this.dataEntrada,
      this.produtoId,
      this.fornecedorId,
      );

  final int id;
  int qtd;
  int min;
  String localizacao;
  String notaFiscal;
  DateTime dataEntrada;
  int produtoId;
  int fornecedorId;
}

class _Pedido {
  _Pedido(this.id, this.data, this.status, this.totalCent, this.clienteId);

  final int id;
  DateTime data;
  String status;
  int totalCent;
  int clienteId;
}

class _Item {
  _Item({
    required this.id,
    required this.qtd,
    required this.precoCent,
    required this.pedidoId,
    required this.produtoId,
  });

  final int id;
  int qtd;
  final int precoCent;
  final int pedidoId;
  final int produtoId;
}

class _Pagamento {
  _Pagamento(
      this.id,
      this.metodo,
      this.data,
      this.status,
      this.valorCent,
      this.pedidoId,
      );

  final int id;
  String metodo;
  DateTime data;
  String status;
  int valorCent;
  int pedidoId;
}
