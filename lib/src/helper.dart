import 'dart:math' show Random;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

abstract class Helper {
  /// What every particle is made up with. Seeded in tests.
  @visibleForTesting
  static Random random = Random();

  static Random get _rand => random;

  static double randomize(double min, double max) =>
      lerpDouble(min, max, _rand.nextDouble())!;

  static Color randomColor() =>
      Colors.primaries[_rand.nextInt(Colors.primaries.length)];

  static bool randomBool() => _rand.nextBool();
}
