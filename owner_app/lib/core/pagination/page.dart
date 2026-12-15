typedef Json = Map<String, dynamic>;

Json jsonObject(Object? value) {
  if (value is! Json) throw const FormatException('Expected an object.');
  return value;
}

class PageQuery {
  PageQuery({
    this.page = 1,
    this.perPage = 25,
    Map<String, String> filters = const {},
  }) : filters = Map.unmodifiable(filters) {
    if (page < 1 ||
        perPage < 1 ||
        perPage > 100 ||
        filters.containsKey('page') ||
        filters.containsKey('per_page')) {
      throw ArgumentError('Invalid bounded pagination parameters.');
    }
  }
  final int page, perPage;
  final Map<String, String> filters;
  Map<String, String> get parameters => {
    ...filters,
    'page': '$page',
    'per_page': '$perPage',
  };
  PageQuery atPage(int number) =>
      PageQuery(page: number, perPage: perPage, filters: filters);
}

class Page<T> {
  Page({
    required List<T> items,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  }) : items = List.unmodifiable(items);
  factory Page.fromJson(Object? value, T Function(Json) decode) {
    final json = jsonObject(value);
    final data = json['data'];
    final current = json['current_page'];
    final last = json['last_page'];
    final size = json['per_page'];
    final total = json['total'];
    if (data is! List ||
        current is! int ||
        current < 1 ||
        last is! int ||
        last < 1 ||
        size is! int ||
        size < 1 ||
        size > 100 ||
        total is! int ||
        total < 0 ||
        data.length > size) {
      throw const FormatException('Invalid pagination envelope.');
    }
    return Page(
      items: data.map((item) => decode(jsonObject(item))).toList(),
      currentPage: current,
      lastPage: last,
      perPage: size,
      total: total,
    );
  }
  final List<T> items;
  final int currentPage, lastPage, perPage, total;
  bool get hasMore => currentPage < lastPage;
}
