import '../utils/texto.dart';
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

  /// Quantidade de dígitos de um CPF (regra da API).
  static const int cpfDigitos = 11;

  /// Regra de negócio: o CPF precisa ter exatamente [cpfDigitos] dígitos
  /// (pontos e traços são ignorados).
  static bool cpfValido(String valor) =>
      Texto.somenteDigitos(valor).length == cpfDigitos;

  factory Cliente.fromJson(Map<String, dynamic> json) => Cliente(
    id: asInt(json['id']),
    cpf: asString(json['cpf']),
    enderecoCompleto: asString(json['enderecoCompleto']),
  );

  Map<String, dynamic> toJson() => {
    'cpf': Texto.somenteDigitos(cpf),
    'enderecoCompleto': enderecoCompleto.trim(),
  };

  @override
  bool operator ==(Object other) => other is Cliente && other.id == id;

  @override
  int get hashCode => id.hashCode;
}