import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/category_entity.dart';

abstract class ICategoriesRepository {
  Future<Either<Failure, List<CategoryEntity>>> getCategories();
}
