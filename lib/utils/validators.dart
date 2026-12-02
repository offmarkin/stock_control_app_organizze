import 'formatters.dart';

/// Validadores reutilizáveis para `TextFormField.validator`.
/// Cada um devolve a mensagem de erro, ou null quando o valor é válido.
/// As regras espelham as validações (Bean Validation) da API Java.
class Validators {
  Validators._();

  static String? obrigatorio(String? valor, [String campo = 'Este campo']) {
    if (valor == null || valor.trim().isEmpty) return '$campo é obrigatório.';
    return null;
  }

  static String? tamanhoMaximo(String? valor, int max, String campo) {
    final vazio = obrigatorio(valor, campo);
    if (vazio != null) return vazio;
    if (valor!.trim().length > max) {
      return '$campo deve ter no máximo $max caracteres.';
    }
    return null;
  }

  static String? nomeCategoria(String? valor) {
    final vazio = obrigatorio(valor, 'O nome');
    if (vazio != null) return vazio;
    final tamanho = valor!.trim().length;
    if (tamanho < 2 || tamanho > 100) {
      return 'O nome deve ter entre 2 e 100 caracteres.';
    }
    return null;
  }

  /// Preço >= 0, aceitando vírgula ou ponto.
  static String? preco(String? valor) {
    final vazio = obrigatorio(valor, 'O preço');
    if (vazio != null) return vazio;
    final numero = Formatters.lerPreco(valor!);
    if (numero == null) return 'Informe um valor válido (ex: 19,90).';
    if (numero < 0) return 'O preço não pode ser negativo.';
    return null;
  }

  /// Inteiro >= [minimo].
  static String? inteiro(String? valor,
      {int minimo = 0, String campo = 'A quantidade'}) {
    final vazio = obrigatorio(valor, campo);
    if (vazio != null) return vazio;
    final numero = int.tryParse(valor!.trim());
    if (numero == null) return 'Informe um número inteiro.';
    if (numero < minimo) {
      return minimo == 0
          ? '$campo não pode ser negativa.'
          : '$campo deve ser maior ou igual a $minimo.';
    }
    return null;
  }

  /// CPF: exatamente 11 dígitos numéricos (regra da API).
  static String? cpf(String? valor) {
    final vazio = obrigatorio(valor, 'O CPF');
    if (vazio != null) return vazio;
    if (Formatters.somenteDigitos(valor!).length != 11) {
      return 'O CPF deve conter exatamente 11 dígitos.';
    }
    return null;
  }

  /// CNPJ: exatamente 14 dígitos numéricos (regra da API).
  static String? cnpj(String? valor) {
    final vazio = obrigatorio(valor, 'O CNPJ');
    if (vazio != null) return vazio;
    if (Formatters.somenteDigitos(valor!).length != 14) {
      return 'O CNPJ deve conter exatamente 14 dígitos.';
    }
    return null;
  }

  static String? email(String? valor) {
    final vazio = obrigatorio(valor, 'O e-mail');
    if (vazio != null) return vazio;
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(valor!.trim());
    return ok ? null : 'Informe um e-mail válido.';
  }
}