import '../utils/formatters.dart';
import 'json_utils.dart';

/// Cliente.
///
/// A API só guarda CPF e endereço (não há nome nem e-mail no `ClienteResponseDTO`).
/// `fromJson` lê (id, cpf, enderecoCompleto); `toJson` gera o `ClienteRequestDTO`
/// (cpf com 11 dígitos, enderecoCompleto).
class Cliente {
  const Cliente({this.id, required this.cpf, required this.enderecoCompleto});

  final int? id;
  final String cpf;
  final String enderecoCompleto;

  String get cpfFormatado => Formatters.cpf(cpf);

  /// Texto curto para identificar o cliente nas telas (a API não tem nome).
  String get rotulo => 'CPF $cpfFormatado';

  factory Cliente.fromJson(Map<String, dynamic> json) => Cliente(
    id: asInt(json['id']),
    cpf: asString(json['cpf']),
    enderecoCompleto: asString(json['enderecoCompleto']),
  );

  Map<String, dynamic> toJson() => {
    'cpf': Formatters.somenteDigitos(cpf),
    'enderecoCompleto': enderecoCompleto.trim(),
  };

  @override
  bool operator ==(Object other) => other is Cliente && other.id == id;

  @override
  int get hashCode => id.hashCode;
}