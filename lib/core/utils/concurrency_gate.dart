import 'dart:async';

/// Limits how many async tasks run concurrently. Extra tasks queue (FIFO) and
/// start only as earlier ones finish.
///
/// Used so a screenful of saved-city cards doesn't fire every network request —
/// and spawn every JSON-parse isolate — at the same instant, which would hitch
/// the first frames of the screen. A handful run at once; the rest stream in.
class ConcurrencyGate {
  ConcurrencyGate(this.maxConcurrent) : assert(maxConcurrent > 0);

  final int maxConcurrent;
  int _active = 0;
  final List<Completer<void>> _waiting = [];

  Future<T> run<T>(Future<T> Function() task) async {
    if (_active >= maxConcurrent) {
      // No free slot: queue and wait to be handed one by a finishing task.
      final completer = Completer<void>();
      _waiting.add(completer);
      await completer.future;
      // We were woken by a hand-off, which kept the slot count as-is on our
      // behalf — so we already own a slot and must NOT increment again.
    } else {
      _active++;
    }
    try {
      return await task();
    } finally {
      if (_waiting.isNotEmpty) {
        // Hand our slot straight to the next waiter without decrementing, so the
        // count never dips between our completion and their start — otherwise a
        // synchronous run() could slip in and push past maxConcurrent.
        _waiting.removeAt(0).complete();
      } else {
        _active--;
      }
    }
  }
}
