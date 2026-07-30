import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:weather_app/core/utils/concurrency_gate.dart';

void main() {
  group('ConcurrencyGate', () {
    test('never runs more than maxConcurrent, even as work arrives mid-hand-off',
        () async {
      final gate = ConcurrencyGate(3);
      var running = 0;
      var peak = 0;
      final gates = <Completer<void>>[];
      final futures = <Future<void>>[];

      void spawn() {
        futures.add(
          gate.run(() async {
            running++;
            if (running > peak) peak = running;
            final c = Completer<void>();
            gates.add(c);
            await c.future;
            running--;
          }),
        );
      }

      // Queue 6; only 3 may start.
      for (var i = 0; i < 6; i++) {
        spawn();
      }
      await _settle();
      expect(running, 3);
      expect(peak, 3);

      // Release started tasks one at a time and inject a bounded number of NEW
      // tasks at the exact moment a slot frees — the hand-off race the gate must
      // contain. `released` catches up to `gates.length` once the extra spawns
      // stop, so the loop terminates.
      var extra = 6;
      var released = 0;
      while (released < gates.length) {
        gates[released].complete();
        released++;
        if (extra > 0) {
          spawn();
          extra--;
        }
        await _settle();
        expect(running, lessThanOrEqualTo(3),
            reason: 'cap exceeded after release $released');
      }

      await Future.wait(futures);
      expect(peak, 3, reason: 'the gate should never run more than 3 at once');
    });

    test('every queued task still completes', () async {
      final gate = ConcurrencyGate(2);
      var done = 0;
      await Future.wait([
        for (var i = 0; i < 12; i++)
          gate.run(() async {
            await Future<void>.delayed(Duration.zero);
            done++;
          }),
      ]);
      expect(done, 12);
    });
  });
}

/// Lets pending microtasks (the gate's completer hand-offs) run.
Future<void> _settle() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}
