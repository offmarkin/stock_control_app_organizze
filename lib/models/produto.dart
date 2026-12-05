import '../constants/app_constants.dart';
import 'categoria.dart';
import 'json_utils.dart';

/// Produto.
///
/// `fromJson` lê o `ProdutoResponseDTO`: id, nome, preco, quantidade, categoria.
/// `toJson` gera o `ProdutoRequestDTO`: sku, nome, precoVenda, unidadeMedida,
/// quantidadeEstoque, categoriaId.
///
/// Observação: o DTO de resposta atual NÃO devolve `sku` nem `unidadeMedida`
/// (por isso são opcionais aqui). Se um dia a API passar a devolvê-los, o app
/// já os lê automaticamente, sem mudar nada.
class Produto {
  const Produto({
    this.id,
    required this.nome,
    required this.preco,
    required this.quantidade,
    this.categoria,
    this.sku,
    this.unidadeMedida,
  });

  final int? id;
  final String nome;
  final double preco;

  /// Saldo global em estoque (`quantidadeEstoque` na API).
  final int quantidade;
  final Categoria? categoria;
  final String? sku;
  final String? unidadeMedida;

  /// Tamanho máximo do SKU (regra da API).
  static const int skuTamanhoMaximo = 20;

  /// Regra de negócio: SKU preenchido e com no máximo [skuTamanhoMaximo]
  /// caracteres.
  static bool skuValido(String valor) {
    final sku = valor.trim();
    return sku.isNotEmpty && sku.length <= skuTamanhoMaximo;
  }

  /// Regra de negócio: o preço não pode ser negativo.
  static bool precoValido(double preco) => preco >= 0;

  /// Sem nenhuma unidade disponível.
  bool get zerado => quantidade <= 0;

  /// Entre 1 e (limite - 1) unidades.
  bool get estoqueBaixo => quantidade > 0 && quantidade < kEstoqueBaixoLimite;

  /// Zerado ou baixo: precisa de atenção.
  bool get emAlerta => zerado || estoqueBaixo;

  factory Produto.fromJson(Map<String, dynamic> json) {
    final categoriaJson = asMap(json['categoria']);
    return Produto(
      id: asInt(json['id']),
      nome: asString(json['nome']),
      preco: asDouble(json['preco']),
      quantidade: asInt(json['quantidade']) ?? 0,
      categoria:
      categoriaJson == null ? null : Categoria.fromJson(categoriaJson),
      sku: json['sku']?.toString(),
      unidadeMedida: json['unidadeMedida']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'sku': (sku ?? '').trim(),
    'nome': nome.trim(),
    'precoVenda': preco,
    'unidadeMedida': (unidadeMedida ?? 'UN').trim(),
    'quantidadeEstoque': quantidade,
    'categoriaId': categoria?.id,
  };

  @override
  bool operator ==(Object other) => other is Produto && other.id == id;

  @override
  int get hashCode => id.hashCode;
}