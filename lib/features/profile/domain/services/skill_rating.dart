import 'dart:math';

/// New skill rating and Elo after a mission result.
class SkillRatingResult {
  const SkillRatingResult({required this.rate, required this.elo});
  final double rate;
  final int elo;
}

/// Elo-style rating update used after each mission.
abstract final class SkillRating {
  /// [score] is the mission result: the performance rate (0–1) when solved,
  /// or 0 when surrendered.
  static SkillRatingResult update({
    required double currentRate,
    required int currentElo,
    required int missionDifficulty,
    required int missionPoints,
    required double score,
  }) {
<<<<<<< HEAD
    final expected = 1 / (1 + pow(10, (missionDifficulty - currentRate) / 4));
=======
    final expected =
        1 / (1 + pow(10, (missionDifficulty - currentRate) / 4));
>>>>>>> e07e4b2ad482001b8beef722c8ab79cf8fa74042
    final k = 0.3 * (1 + 0.5 * (missionDifficulty / 10));
    final adjustedScore = score * (1 + 0.1 * (missionPoints / 2500));
    final delta = k * (adjustedScore - expected);

    var elo = currentElo + (delta * 100).toInt();
    if (elo < 0) elo = 0;

    final newRate = (currentRate + delta).clamp(0.0, 10.0);
    final rate = double.parse(newRate.clamp(1, 10).toStringAsFixed(2));
    return SkillRatingResult(rate: rate, elo: elo);
  }
}
