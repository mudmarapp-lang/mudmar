import '../../../../core/network/dio_client.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../models/category_model.dart';

class CategoriesRemoteDataSource {
  final DioClient _dioClient;
  final String locale;

  CategoriesRemoteDataSource(this._dioClient, {this.locale = 'ar'});

  Future<List<CategoryModel>> getCategories() async {
    final response = await _dioClient.dio.get('/categories');
    final categoriesList = response.data['categories'] as List;
    return categoriesList.map((json) => CategoryModel.fromJson(json, locale)).toList();
  }
}
