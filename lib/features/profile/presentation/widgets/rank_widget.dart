import 'package:flutter/material.dart';
import 'package:pfe_test/core/presentation/widgets/bits.dart';
import 'package:pfe_test/core/theme/app_theme.dart';
import 'package:pfe_test/features/profile/domain/entities/rank.dart';

/// The bug that stands for a rank.
class RankImage extends StatelessWidget {
  const RankImage({super.key, required this.rank, required this.size});

  final Rank rank;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      rank.image,
      height: size,
      width: size,
      cacheHeight: (size * MediaQuery.devicePixelRatioOf(context)).round(),
      semanticLabel: rank.name,
    );
  }
}

/// The rank of a player and the way to the next one.
class RankProgress extends StatelessWidget {
  const RankProgress({super.key, required this.elo});

  final int elo;

  @override
  Widget build(BuildContext context) {
    final rank = Rank.fromElo(elo);
    final textTheme = context.theme.textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RankImage(rank: rank, size: 150),
        const SizedBox(height: 8),
        Text(rank.name, style: textTheme.headlineMedium),
        const SizedBox(height: 14),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: rank.progress(elo)),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutQuart,
          builder: (context, value, _) => Bits(value: value, size: 20),
        ),
        const SizedBox(height: 10),
        Text(rank.describe(elo),
            textAlign: TextAlign.center, style: textTheme.bodyMedium),
      ],
    );
  }
}
