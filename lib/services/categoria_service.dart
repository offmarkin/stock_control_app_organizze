import '../constants/api_constants.dart';
import 'api_client.dart';
import 'crud_service.dart';

/// Endpoints de `/categorias`.
class CategoriaService extends CrudService {
  CategoriaService(ApiClient api) : super(api, ApiConstants.categorias);
}