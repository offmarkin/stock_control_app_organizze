import '../constants/api_constants.dart';
import 'api_client.dart';
import 'crud_service.dart';

/// Endpoints de `/fornecedores`.
class FornecedorService extends CrudService {
  FornecedorService(ApiClient api) : super(api, ApiConstants.fornecedores);
}