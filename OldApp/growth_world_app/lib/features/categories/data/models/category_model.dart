import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/category_entity.dart';

part 'category_model.g.dart';

@JsonSerializable()
class CategoryModel extends CategoryEntity {
  CategoryModel({
    required super.id,
    required super.slug,
    required super.name,
    super.icon,
    super.image,
    required super.isBookable,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json, [String locale = 'ar']) {
    final jsonWithId = Map<String, dynamic>.from(json);
    if (jsonWithId.containsKey('_id') && !jsonWithId.containsKey('id')) {
      jsonWithId['id'] = jsonWithId['_id'];
    }
    
    // Extract the requested locale or fallback to 'ar'
    if (jsonWithId['name'] is Map) {
      jsonWithId['name'] = jsonWithId['name'][locale] ?? jsonWithId['name']['ar'] ?? '';
    }
    
    // Some backend results might omit isBookable if false
    jsonWithId['isBookable'] = jsonWithId['isBookable'] ?? false;
    
    return _$CategoryModelFromJson(jsonWithId);
  }

  Map<String, dynamic> toJson() => _$CategoryModelToJson(this);
}
