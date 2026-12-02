import '../utils/formatters.dart';
import 'json_utils.dart';

/// Fornecedor.
///
/// `fromJson` lê o `FornecedorResponseDTO` (id, cnpj, razaoSocial, contatoVendedor);
/// `toJson` gera o `FornecedorRequestDTO` (cnpj com 14 dígitos, razaoSocial, contatoVendedor).
class Fornecedor {
  const Fornecedor({
    this.id,
    required this.cnpj,
    required this.razaoSocial,
    required this.contatoVendedor,
  });

  final int? id;
  final String cnpj;
  final String razaoSocial;
  final String contatoVendedor;

  String get cnpjFormatado => Formatters.cnpj(cnpj);

  factory Fornecedor.fromJson(Map<String, dynamic> json) => Fornecedor(
    id: asInt(json['id']),
    cnpj: asString(json['cnpj']),
    razaoSocial: asString(json['razaoSocial']),
    contatoVendedor: asString(json['contatoVendedor']),
  );

  Map<String, dynamic> toJson() => {
    'cnpj': Formatters.somenteDigitos(cnpj),
    'razaoSocial': razaoSocial.trim(),
    'contatoVendedor': contatoVendedor.trim(),
  };

  @override
  bool operator ==(Object other) => other is Fornecedor && other.id == id;

  @override
  int get hashCode => id.hashCode;
}