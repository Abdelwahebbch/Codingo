import 'package:cloud_firestore/cloud_firestore.dart';

/// Filters, order and limit of a table read.
///
/// Unlike Firestore's own query object it has a stable [signature], which
/// identifies the query in the cache.
class RowQuery {
  const RowQuery({
    this.equal = const {},
    this.greaterThan = const {},
    this.atLeast = const {},
    this.lessThan = const {},
    this.newestFirst = false,
    this.limit,
  });

  final Map<String, Object> equal;
  final Map<String, Object> greaterThan;
  final Map<String, Object> atLeast;
  final Map<String, Object> lessThan;

  /// Orders by creation time, newest first.
  final bool newestFirst;
  final int? limit;

  String get signature =>
      '$equal > $greaterThan >= $atLeast < $lessThan $newestFirst $limit';

  Query<Map<String, dynamic>> apply(Query<Map<String, dynamic>> query) {
    var q = query;
    equal.forEach((field, value) => q = q.where(field, isEqualTo: value));
    greaterThan
        .forEach((field, value) => q = q.where(field, isGreaterThan: value));
    atLeast.forEach(
        (field, value) => q = q.where(field, isGreaterThanOrEqualTo: value));
    lessThan.forEach((field, value) => q = q.where(field, isLessThan: value));
    if (newestFirst) q = q.orderBy('createdAt', descending: true);
    if (limit != null) q = q.limit(limit!);
    return q;
  }
}
