import 'json_utils.dart';
import 'produto.dart';

/// Lote / entrada de estoque.
///
/// `fromJson` lê o `EstoqueResponseDTO`: id, quantidadeAtual, quantidadeMinima,
/// localizacao, produto (aninhado).
/// `toJson` gera o `EstoqueRequestDTO`: quantidadeAtual, quantidadeMinima,
/// localizacao, produtoId, fornecedorId, notaFiscal.
///
/// A resposta da API não traz fornecedor nem nota fiscal, por isso
/// [fornecedorId] e [notaFiscal] só existem em objetos criados no app para envio.
class Estoque {
  const Estoque({
    this.id,
    required this.quantidadeAtual,
    required this.quantidadeMinima,
    required this.localizacao,
    this.produto,
    this.produtoId,
    this.fornecedorId,
    this.notaFiscal,
  });

  final int? id;
  final int quantidadeAtual;
  final int quantidadeMinima;
  final String localizacao;
  final Produto? produto;
  final int? produtoId;
  final int? fornecedorId;
  final String? notaFiscal;

  /// Mesma regra do backend: quantidade atual <= quantidade mínima.
  bool get abaixoDoMinimo => quantidadeAtual <= quantidadeMinima;

  /// Menor quantidade aceita num lote: uma entrada nova precisa de pelo menos
  /// 1 unidade (regra da API); o ajuste de um lote existente pode zerá-lo.
  static int quantidadeMinimaPermitida({required bool novaEntrada}) =>
      novaEntrada ? 1 : 0;

  factory Estoque.fromJson(Map<String, dynamic> json) {
    final produtoJson = asMap(json['produto']);
    final produto = produtoJson == null ? null : Produto.fromJson(produtoJson);
    return Estoque(
      id: asInt(json['id']),
      quantidadeAtual: asInt(json['quantidadeAtual']) ?? 0,
      quantidadeMinima: asInt(json['quantidadeMinima']) ?? 0,
      localizacao: asString(json['localizacao']),
      produto: produto,
      produtoId: produto?.id,
    );
  }

  Map<String, dynamic> toJson() => {
    'quantidadeAtual': quantidadeAtual,
    'quantidadeMinima': quantidadeMinima,
    'localizacao': localizacao.trim(),
    'produtoId': produtoId ?? produto?.id,
    'fornecedorId': fornecedorId,
    'notaFiscal': (notaFiscal ?? '').trim(),
  };
}