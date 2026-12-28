import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:confetti/src/helper.dart';
import 'package:confetti/src/particle.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _frameRates = [24, 30, 60, 90, 120, 144];

/// Enough to throw a light particle around, as strongly as confetti gets.
ParticleSystem _system({
  double emissionFrequency = 0,
  int numberOfParticles = 200,
  double force = 100,
}) =>
    ParticleSystem(
      emissionFrequency: emissionFrequency,
      numberOfParticles: numberOfParticles,
      maxBlastForce: force,
      minBlastForce: force * 0.7,
      blastDirection: -pi / 2,
      blastDirectionality: BlastDirectionality.directional,
      colors: const [Color(0xFF00FF00)],
      minimumSize: const Size(6, 3),
      maximumSize: const Size(12, 6),
      particleDrag: 0.3,
      gravity: 0.3,
    )
      ..screenSize = const Size(4000, 4000)
      ..particleSystemPosition = const Offset(2000, 2000)
      ..startParticleEmission();

void main() {
  // Every run throws the same particles.
  setUp(() => Helper.random = Random(7));

  test('particles are in the same place at every frame rate', () {
    List<Offset> after(double seconds, int frameRate) {
      Helper.random = Random(7);
      final system = _system()..update(0);
      for (var i = 0; i < (seconds * frameRate).round(); i++) {
        system.update(1 / frameRate);
      }
      return [for (final particle in system.particles) particle.location];
    }

    for (final seconds in [0.25, 0.5, 1.0, 3.0]) {
      final expected = after(seconds, 120);
      final travelled =
          expected.map((o) => o.distance).reduce((a, b) => a + b) / 200;
      expect(travelled, greaterThan(40));
      for (final frameRate in _frameRates) {
        final actual = after(seconds, frameRate);
        var off = 0.0;
        for (var i = 0; i < actual.length; i++) {
          off += (actual[i] - expected[i]).distance / actual.length;
        }
        expect(off, lessThan(travelled * 0.06),
            reason: '$seconds s at $frameRate Hz');
      }
    }
  });

  test('light particles thrown hard stay together with the others', () {
    for (final frameRate in _frameRates) {
      final system = _system(force: 300)..update(0);
      for (var i = 0; i < frameRate; i++) {
        system.update(1 / frameRate);
      }
      expect(system.activeNumberOfParticles, 200, reason: '$frameRate Hz');
      for (final particle in system.particles) {
        expect(particle.location.distance, inExclusiveRange(1, 1000));
      }
    }
  });

  test('as many particles are emitted at every frame rate', () {
    double emittedIn100Ms(int frameRate) {
      const bursts = 4000;
      var emitted = 0;
      for (var burst = 0; burst < bursts; burst++) {
        final system = _system(emissionFrequency: 0.2, numberOfParticles: 1)
          ..update(0);
        // To the last whole frame, and what is left of the 100 ms.
        final frames = frameRate ~/ 10;
        for (var i = 0; i < frames; i++) {
          system.update(1 / frameRate);
        }
        system.update(0.1 - frames / frameRate);
        emitted += system.numberOfParticles;
      }
      return emitted / bursts;
    }

    // The first burst, and a chance of 20% in each 60th of a second. A
    // little less, as one step emits once at most.
    for (final frameRate in _frameRates) {
      expect(emittedIn100Ms(frameRate), closeTo(1 + 6 * 0.21, 0.12),
          reason: '$frameRate Hz');
    }
  });

  testWidgets('the widget moves its particles by the time of the frames', (
    tester,
  ) async {
    Future<List<Offset>> after(Duration time, int frameRate) async {
      Helper.random = Random(7);
      final controller = ConfettiController(
        duration: const Duration(milliseconds: 100),
      )..play();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: ConfettiWidget(
              key: ValueKey(frameRate),
              confettiController: controller,
              blastDirection: -pi / 2,
              emissionFrequency: 0,
              numberOfParticles: 50,
              canvas: const Size(800, 600),
            ),
          ),
        ),
      );
      final frame = Duration(microseconds: 1000000 ~/ frameRate);
      await tester.pump();
      for (var elapsed = Duration.zero; elapsed < time; elapsed += frame) {
        await tester.pump(frame);
      }
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((paint) => paint.foregroundPainter)
          .whereType<ParticlePainter>()
          .single;
      final locations = [
        for (final particle in painter.particles) particle.location,
      ];
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      return locations;
    }

    const time = Duration(milliseconds: 500);
    final expected = await after(time, 120);
    expect(expected, hasLength(50));
    expect(expected.map((o) => o.distance).reduce(max), greaterThan(50));
    for (final frameRate in [30, 60]) {
      final actual = await after(time, frameRate);
      for (var i = 0; i < actual.length; i++) {
        expect((actual[i] - expected[i]).distance, lessThan(6),
            reason: '$frameRate Hz');
      }
    }
  });
}
