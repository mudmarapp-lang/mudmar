class CategoryEntity {
  final String id;
  final String slug;
  final String name;
  final String? icon;
  final String? image;
  final bool isBookable;

  CategoryEntity({
    required this.id,
    required this.slug,
    required this.name,
    this.icon,
    this.image,
    required this.isBookable,
  });
}
