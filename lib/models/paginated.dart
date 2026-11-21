class Paginated<T> {
  const Paginated({
    required this.count,
    required this.results,
    this.next,
    this.previous,
  });

  final int count;
  final List<T> results;
  final String? next;
  final String? previous;

  bool get hasMore => next != null && next!.isNotEmpty;

  factory Paginated.fromJson(dynamic json, T Function(Map<String, dynamic> item) fromItem) {
    if (json is List) {
      final items = json.whereType<Map>().map((e) => fromItem(Map<String, dynamic>.from(e))).toList();
      return Paginated(count: items.length, results: items);
    }
    final map = json is Map ? Map<String, dynamic>.from(json) : <String, dynamic>{};
    final raw = map['results'];
    final items = raw is List
        ? raw.whereType<Map>().map((e) => fromItem(Map<String, dynamic>.from(e))).toList()
        : <T>[];
    return Paginated(
      count: (map['count'] as num?)?.toInt() ?? items.length,
      results: items,
      next: map['next']?.toString(),
      previous: map['previous']?.toString(),
    );
  }
}
