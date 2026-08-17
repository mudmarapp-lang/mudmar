import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:Mudmar_app/features/categories/data/datasources/categories_remote_datasource.dart';
import 'package:Mudmar_app/features/categories/data/repositories/categories_repository_impl.dart';
import 'package:Mudmar_app/features/categories/domain/entities/category_entity.dart';
import 'package:Mudmar_app/features/categories/domain/repositories/i_categories_repository.dart';
import 'package:Mudmar_app/features/categories/domain/usecases/get_categories_usecase.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/usecases/usecase.dart';

import '../../../../core/di/locale_provider.dart';

final categoriesRemoteDataSourceProvider = Provider<CategoriesRemoteDataSource>(
  (ref) {
    final locale = ref.watch(localeProvider);
    return CategoriesRemoteDataSource(DioClient(), locale: locale.languageCode);
  },
);

final categoriesRepositoryProvider = Provider<ICategoriesRepository>((ref) {
  return CategoriesRepositoryImpl(
    remoteDataSource: ref.watch(categoriesRemoteDataSourceProvider),
  );
});

final getCategoriesUseCaseProvider = Provider<GetCategoriesUseCase>((ref) {
  return GetCategoriesUseCase(ref.watch(categoriesRepositoryProvider));
});

final categoriesProvider = FutureProvider<List<CategoryEntity>>((ref) async {
  final usecase = ref.watch(getCategoriesUseCaseProvider);
  final result = await usecase(const NoParams());

  return result.fold(
    (failure) => throw Exception(failure.message),
    (categories) => categories,
  );
});
