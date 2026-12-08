import 'dart:async';

/// Memastikan mutasi state game lintas UseCase dan ViewModel dieksekusi secara
/// serial sehingga pemajuan waktu (+1 / Tidur) tidak pernah bentrok dengan aksi
/// perawatan peliharaan (Beri Makan / Bermain / Adopsi).
class GameActionLock {
  Future<void> _pending = Future<void>.value();

  Future<T> run<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _pending = _pending.then((_) async {
      try {
        final result = await action();
        completer.complete(result);
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }
}