import 'json_utils.dart';

/// Categoria de produtos.
///
/// `fromJson` lê o `CategoriaResponseDTO` (id, nome);
/// `toJson` gera o `CategoriaRequestDTO` (nome).
class Categoria {
  const Categoria({this.id, required this.nome});

  final int? id;
  final String nome;

  /// Limites do nome da categoria (regra da API).
  static const int nomeTamanhoMinimo = 2;
  static const int nomeTamanhoMaximo = 100;

  /// Regra de negócio: nome com entre [nomeTamanhoMinimo] e
  /// [nomeTamanhoMaximo] caracteres.
  static bool nomeValido(String valor) {
    final tamanho = valor.trim().length;
    return tamanho >= nomeTamanhoMinimo && tamanho <= nomeTamanhoMaximo;
  }

  factory Categoria.fromJson(Map<String, dynamic> json) => Categoria(
    id: asInt(json['id']),
    nome: asString(json['nome']),
  );

  Map<String, dynamic> toJson() => {'nome': nome.trim()};

  // Igualdade por id: necessária para o Dropdown reconhecer o item
  // selecionado mesmo depois de a lista ser recarregada da API.
  @override
  bool operator ==(Object other) => other is Categoria && other.id == id;

  @override
  int get hashCode => id.hashCode;
}