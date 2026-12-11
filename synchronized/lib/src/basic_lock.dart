import 'dart:async';

import 'package:synchronized/src/timeout_utils.dart';
import 'package:synchronized/synchronized.dart';

/// Basic (non-reentrant) lock
class BasicLock implements Lock {
  /// The last running block
  Future<dynamic>? last;

  @override
  bool get locked => last != null;

  @override
  bool get canLock => !locked;

  @override
  Future<T> synchronized<T>(
    FutureOr<T> Function() func, {
    Duration? timeout,
  }) async {
    timeout = lockWaitTimeout(timeout);
    final prev = last;
    final completer = Completer<void>.sync();
    last = completer.future;
    // Whether the previous block is done (it never completes with an error).
    var prevDone = prev == null;
    try {
      // If there is a previous running block, wait for it
      if (prev != null) {
        if (timeout != null) {
          // This could throw a timeout error
          await prev.timeout(timeout);
        } else {
          await prev;
        }
        prevDone = true;
      }

      // Run the function and return the result
      var result = func();
      if (result is Future) {
        return await result;
      } else {
        return result;
      }
    } finally {
      // Cleanup
      // waiting for the previous task to be done in case of timeout
      void complete() {
        // Only mark it unlocked when the last one complete
        if (identical(last, completer.future)) {
          last = null;
        }
        completer.complete();
      }

      // In case of timeout, wait for the previous one to complete too
      // before marking this task as complete. Once the previous one is done
      // (lock acquired after waiting), release at once: deferring it would
      // leave the lock marked as locked after the call completed.
      if (!prevDone) {
        // But we still returns immediately
        // ignore: unawaited_futures
        prev!.then((_) {
          complete();
        });
      } else {
        complete();
      }
    }
  }

  @override
  String toString() {
    return 'Lock[${identityHashCode(this)}]';
  }

  @override
  bool get inLock => locked;
}
