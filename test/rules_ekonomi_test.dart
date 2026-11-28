// Boşta ekonomi kuralları (QA turu): para hiç eksiye düşmez, fiyatlar
// geometrik büyür, toplu alım fiyatı tek tek alımların toplamıdır, prestij
// kazancı √(kazanç/eşik) ve sıfırlar, gelir hiç NaN/sonsuz/eksi olmaz.
// Referans: AdVenture Capitalist / Cookie Clicker tarzı boşta ekonomi
// (geometrik fiyat, kilometre taşı çarpanı, prestij karekök yasası).
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:studio_core/core/rng.dart';
// ignore: implementation_imports
import 'package:simulasyon_motoru/src/economy.dart';

void main() {
  final themes = [
    IdleTheme.lantern, IdleTheme.mine, IdleTheme.factory, IdleTheme.farm, IdleTheme.aquarium, //
    IdleTheme.zen, IdleTheme.bee, IdleTheme.tea, IdleTheme.space, IdleTheme.zoo,
  ];

  IdlePuzzle? puzzle(int theme, int d, int seed) => makeIdle(theme, d, SeededRandom(seed));

  test('toplu alım fiyatı tek tek alımların toplamı; alabileceği en çok adet doğru', () {
    final z = puzzle(IdleTheme.lantern, 3, 11)!;
    final e = Econ(z)..coins = 1e7;
    for (var k = 0; k < z.p; k++) {
      var sum = 0.0;
      for (var i = 0; i < 12; i++) {
        sum += z.cost0[k] * math.pow(z.growth, e.n[k] + i);
      }
      expect(e.costMany(k, 12), closeTo(sum, sum * 1e-9));
      final a = e.affordable(k);
      expect(e.costMany(k, a), lessThanOrEqualTo(e.coins));
      if (a < 1000) expect(e.costMany(k, a + 1), greaterThan(e.coins));
    }
  });

  test('kilometre taşları 10/25/50/100/200 adette ikiye katlar', () {
    expect(Econ.mile(9), 1);
    expect(Econ.mile(10), 2);
    expect(Econ.mile(25), 4);
    expect(Econ.mile(50), 8);
    expect(Econ.mile(100), 16);
    expect(Econ.mile(200), 32);
    expect(Econ.mile(100000), 32);
  });

  test('parası yetmeyen alım reddedilir, para eksiye düşmez', () {
    final z = puzzle(IdleTheme.mine, 5, 3)!;
    final e = Econ(z)..coins = 5;
    expect(e.buyProducer(0), isFalse);
    expect(e.buyProducer(0, 0), isFalse);
    expect(e.buyProducer(0, -3), isFalse);
    expect(e.buyUpgrade(0), z.upg[0].cost <= 5);
    expect(e.coins, greaterThanOrEqualTo(0));
    e.coins = 1e300;
    expect(e.buyProducer(0, 1000000), isFalse, reason: 'sonsuz fiyat');
    expect(e.coins, 1e300);
  });

  test('prestij: √(kazanç/eşik) puan, koşu sıfırlanır, bölüm ilerlemesi korunur', () {
    final z = puzzle(IdleTheme.factory, 4, 7)!;
    final e = Econ(z);
    e.earn(z.pt * 9.5);
    expect(e.prestigeGain, 3);
    final lvl = e.levelEarned;
    final before = e.income;
    e.prestige();
    expect(e.points, 3);
    expect(e.coins, 15);
    expect(e.runEarned, 0);
    expect(e.levelEarned, lvl);
    expect(e.n.every((x) => x == 0), isTrue);
    expect(e.income, greaterThanOrEqualTo(0));
    expect(before, greaterThanOrEqualTo(0));
    // Eşiğin altında prestij yok.
    final f = Econ(z)..earn(z.pt * 0.99);
    expect(f.prestigeGain, 0);
    f.prestige();
    expect(f.points, 0);
  });

  test('bütün temalarda bot 10 bölüm boyu oynar: para ≥ 0, gelir sonlu, değerler NaN değil', () {
    for (final th in themes) {
      for (final d in [1, 2, 3, 5, 10]) {
        final z = puzzle(th, d, 1000 + d);
        if (z == null) continue;
        final e = Econ(z);
        for (var s = 0; s < z.limit; s++) {
          e.botSecond();
          expect(e.coins, greaterThanOrEqualTo(-1e-6), reason: 'tema $th d$d s$s');
          expect(e.income.isFinite, isTrue);
          expect(e.income, greaterThanOrEqualTo(0));
          expect(e.store, lessThanOrEqualTo(e.storeCap + 1e-6));
          expect(e.clean, inInclusiveRange(0, 1));
        }
        expect(e.reached, isTrue, reason: 'tema $th d$d: bot hedefe ulaşmalı');
      }
    }
  });

  test('uzun süre (2 sa) adımlamada taşma yok', () {
    final z = puzzle(IdleTheme.space, 10, 5)!;
    final e = Econ(z);
    for (var s = 0; s < 600; s++) {
      e.botSecond();
    }
    for (var i = 0; i < 7200; i++) {
      e.step(1);
    }
    expect(e.coins.isFinite, isTrue);
    expect(e.levelEarned.isFinite, isTrue);
  });
}
