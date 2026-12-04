import '../constants/api_constants.dart';
import 'api_client.dart';
import 'crud_service.dart';

/// Endpoints de `/pagamentos`.
class PagamentoService extends CrudService {
  PagamentoService(ApiClient api) : super(api, ApiConstants.pagamentos);
}