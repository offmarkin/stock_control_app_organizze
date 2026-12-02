/// Constantes de acesso à API REST (Spring Boot).
///
/// O endereço base pode ser trocado sem editar o código, usando:
///   flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8080
///
/// Valores típicos:
///  - Emulador Android ........ http://10.0.2.2:8080  (padrão)
///  - Simulador iOS / Desktop . http://localhost:8080
///  - Celular físico .......... http://<IP-do-PC-na-rede>:8080
class ApiConstants {
  ApiConstants._();

  /// Modo demonstração: o app usa um servidor FALSO em memória
  /// (`lib/mock/mock_api_server.dart`) e não precisa da API no ar.
  ///
  /// Ligado por padrão. Para usar a API real:
  ///   flutter run --dart-define=USE_MOCK=false
  /// (ou troque o `defaultValue` abaixo para `false`).
  static const bool usarDadosFicticios = bool.fromEnvironment(
    'USE_MOCK',
    defaultValue: true,
  );

  /// URL base da API.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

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