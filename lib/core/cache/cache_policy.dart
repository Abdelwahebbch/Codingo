/// How a read uses the cache.
class CachePolicy {
  /// Always asks the network; uses the cached copy only when offline and it
  /// is at most [maxStale] old. For data that changes outside the app.
  const CachePolicy.networkFirst({this.maxStale = const Duration(days: 7)})
      : ttl = Duration.zero;

  /// Uses the cached copy while it is younger than [ttl], otherwise asks the
  /// network (and still falls back to a copy up to [maxStale] old when
  /// offline). For data that mostly changes through this app.
  const CachePolicy.cacheFirst(this.ttl,
      {this.maxStale = const Duration(days: 7)});

  /// How long a cached copy is used without asking the network.
  final Duration ttl;

  /// The oldest cached copy still worth showing when offline.
  final Duration maxStale;

  bool get prefersCache => ttl > Duration.zero;

  /// Profile and other user data changed by cloud functions too.
  static const fresh = CachePolicy.networkFirst();

  /// User data only this app changes (goals, learning path progress).
  static const userOwned = CachePolicy.cacheFirst(Duration(minutes: 15));

  /// Leaderboard rank: fine if a few minutes old.
  static const rank = CachePolicy.cacheFirst(Duration(minutes: 5));

  /// Rarely changing reference data (mission templates).
  static const reference = CachePolicy.cacheFirst(Duration(days: 1));
}
