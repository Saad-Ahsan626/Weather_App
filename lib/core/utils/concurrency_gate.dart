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
      final completer = Completer<void>();
      _waiting.add(completer);
      await completer.future;
    }
    _active++;
    try {
      return await task();
    } finally {
      _active--;
      if (_waiting.isNotEmpty) _waiting.removeAt(0).complete();
    }
  }
}
