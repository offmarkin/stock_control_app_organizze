import '../models/pagamento.dart';
import '../services/pagamento_service.dart';
import 'base_repository.dart';

/// Acesso aos pagamentos (`/pagamentos`).
class PagamentoRepository extends BaseRepository {
  PagamentoRepository(this._service);

  final PagamentoService _service;

  Future<List<Pagamento>> listar() async {
    final resposta = await enviar(_service.listar);
    return lista(resposta).map(Pagamento.fromJson).toList();
  }

  /// POST /pagamentos. A API exige pedido ABERTO e `valorPago` igual ao total.
  Future<Pagamento> registrar(Pagamento pagamento) async {
    final resposta = await enviar(() => _service.criar(pagamento.toJson()));
    return Pagamento.fromJson(objeto(resposta));
  }
}
