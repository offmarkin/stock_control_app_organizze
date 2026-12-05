import '../utils/texto.dart';
import 'erro_de_validacao.dart';

/// Validações e leituras de campos de formulário, compartilhadas pelos
/// ViewModels.
///
/// A View só liga o `validator:` do `TextFormField` a um método `validarX` do
/// seu ViewModel; quem decide se o texto é aceito (e qual mensagem mostrar) é o
/// ViewModel. As regras de negócio puras (tamanho do SKU, dígitos do CPF...)
/// ficam nos Models e são apenas consultadas aqui.
///
/// Cada método `validar...` devolve a mensagem de erro, ou null quando o valor
/// é válido.
mixin ValidacaoDeFormulario {
  String? obrigatorio(String? valor, [String campo = 'Este campo']) {
    if (valor == null || valor.trim().isEmpty) return '$campo é obrigatório.';
    return null;
  }

  /// Inteiro >= [minimo].
  String? inteiroMinimo(
    String? valor, {
    int minimo = 0,
    String campo = 'A quantidade',
  }) {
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

  /// Converte o texto digitado em inteiro. Lança [ErroDeValidacao] se não for
  /// um número (não acontece quando o `validator:` do campo já passou).
  int lerInteiro(String texto, [String campo = 'A quantidade']) {
    final numero = int.tryParse(texto.trim());
    if (numero == null) {
      throw ErroDeValidacao('$campo deve ser um número inteiro.');
    }
    return numero;
  }

  /// Converte o texto digitado ("12,50") em preço. Lança [ErroDeValidacao] se
  /// não for um valor válido.
  double lerPreco(String texto) {
    final numero = Texto.lerPreco(texto);
    if (numero == null) {
      throw const ErroDeValidacao('Informe um valor válido (ex: 19,90).');
    }
    return numero;
  }
}
