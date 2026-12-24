import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pfe_test/features/profile/domain/entities/rank.dart';

void main() {
  test('names the rank of an Elo like the website', () {
    expect(Rank.fromElo(0).name, 'Nit 1');
    expect(Rank.fromElo(199).name, 'Nit 1');
    expect(Rank.fromElo(200).name, 'Nit 2');
    expect(Rank.fromElo(540).name, 'Loopillar 2');
    expect(Rank.fromElo(2199).name, 'Scarabyte 3');
    expect(Rank.fromElo(2200).name, 'Monarch');
    expect(Rank.fromElo(9000).name, 'Monarch');
  });

  test('measures the way to the next rank', () {
    expect(Rank.fromElo(100).progress(100), 0.5);
    expect(Rank.fromElo(540).progress(540), closeTo(0.4, 1e-9));
    expect(Rank.fromElo(2500).progress(2500), 1);
    expect(Rank.fromElo(540).describe(540),
        '540 Elo, 60 more to become Loopillar 3');
    expect(Rank.fromElo(2500).describe(2500), '2500 Elo, the last form');
  });

  test('has a picture for every rank', () {
    for (var elo = 100; elo <= 2200; elo += 100) {
      expect(File(Rank.fromElo(elo).image).existsSync(), isTrue);
    }
  });
}
