import '../utils/texto.dart';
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

  /// Quantidade de dígitos de um CNPJ (regra da API).
  static const int cnpjDigitos = 14;

  /// Regra de negócio: o CNPJ precisa ter exatamente [cnpjDigitos] dígitos
  /// (pontos, barra e traço são ignorados).
  static bool cnpjValido(String valor) =>
      Texto.somenteDigitos(valor).length == cnpjDigitos;

  factory Fornecedor.fromJson(Map<String, dynamic> json) => Fornecedor(
    id: asInt(json['id']),
    cnpj: asString(json['cnpj']),
    razaoSocial: asString(json['razaoSocial']),
    contatoVendedor: asString(json['contatoVendedor']),
  );

  Map<String, dynamic> toJson() => {
    'cnpj': Texto.somenteDigitos(cnpj),
    'razaoSocial': razaoSocial.trim(),
    'contatoVendedor': contatoVendedor.trim(),
  };

  @override
  bool operator ==(Object other) => other is Fornecedor && other.id == id;

  @override
  int get hashCode => id.hashCode;
}