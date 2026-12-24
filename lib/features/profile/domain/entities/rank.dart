/// The form a player has reached with their Elo: from Nit 1 to Monarch.
///
/// The website shows the same names (`src/domain/progress.ts` in
/// Codingo-Web), so change both together.
class Rank {
  const Rank._(this.number);

  factory Rank.fromElo(int elo) => Rank._((elo ~/ 100).clamp(1, last));

  static const last = 22;
  static const species = [
    'Nit',
    'Loopillar',
    'Constant',
    'Bracketle',
    'Beeta',
    'Mantissa',
    'Scarabyte',
    'Monarch',
  ];

  /// From 1 to [last].
  final int number;

  bool get isLast => number == last;

  String get name {
    final kind = species[(number - 1) ~/ 3];
    return isLast ? kind : '$kind ${(number - 1) % 3 + 1}';
  }

  String get image => 'assets/ranks/$number.webp';

  /// The next form, or null for the last one.
  Rank? get next => isLast ? null : Rank._(number + 1);

  /// Lowest Elo of this rank. The first one also covers the first 100 points.
  int get floor => number == 1 ? 0 : number * 100;

  /// How far [elo] is on the way to [next], from 0 to 1.
  double progress(int elo) {
    final to = next?.floor;
    if (to == null) return 1;
    return ((elo - floor) / (to - floor)).clamp(0.0, 1.0);
  }

  /// Says how much Elo is missing until [next].
  String describe(int elo) => next == null
      ? '$elo Elo, the last form'
      : '$elo Elo, ${next!.floor - elo} more to become ${next!.name}';
}
