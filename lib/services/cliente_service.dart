import '../constants/api_constants.dart';
import 'api_client.dart';
import 'crud_service.dart';

/// Endpoints de `/clientes`.
class ClienteService extends CrudService {
  ClienteService(ApiClient api) : super(api, ApiConstants.clientes);
}