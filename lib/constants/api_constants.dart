import 'package:flutter/foundation.dart';

/// Constantes de acesso à API REST (Spring Boot).
///
/// O endereço base pode ser trocado sem editar o código, usando:
///   flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8080
///
/// Quando `API_BASE_URL` não é informada, o endereço padrão depende da
/// plataforma (veja [baseUrl]):
///  - Emulador Android ........ http://10.0.2.2:8080
///  - Web / iOS / Desktop ..... http://localhost:8080
///  - Celular físico .......... informe http://<IP-do-PC-na-rede>:8080
class ApiConstants {
  ApiConstants._();

  /// Valor de `--dart-define=API_BASE_URL=...` (vazio quando não informado).
  static const String _baseUrlInformada = String.fromEnvironment(
    'API_BASE_URL',
  );

  /// URL base da API, sem barra no final.
  static String get baseUrl {
    final informada = _baseUrlInformada.trim();
    if (informada.isNotEmpty) {
      return informada.endsWith('/')
          ? informada.substring(0, informada.length - 1)
          : informada;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080'; // o PC visto de dentro do emulador Android
    }
    return 'http://localhost:8080';
  }

  /// Tempo máximo de espera por uma resposta.
  static const Duration timeout = Duration(seconds: 15);

  // Caminhos dos recursos (iguais aos @RequestMapping dos controllers Java).
  static const String produtos = '/produtos';
  static const String categorias = '/categorias';
  static const String fornecedores = '/fornecedores';
  static const String estoques = '/estoques';
  static const String clientes = '/clientes';
  static const String pedidos = '/pedidos';
  static const String itensPedido = '/itens-pedido';
  static const String pagamentos = '/pagamentos';
}
