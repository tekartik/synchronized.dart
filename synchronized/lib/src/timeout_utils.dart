/// True on the web (dart2js, dart2wasm), where a Dart `Timer` is a
/// `setTimeout`.
const _isWeb = bool.fromEnvironment('dart.library.js_interop');

/// The longest delay of a `setTimeout`: its delay is a 32 bit signed int of
/// milliseconds (about 24.8 days), a longer one fires at once.
const _webTimerMaxDuration = Duration(milliseconds: 0x7fffffff);

/// The [timeout] to use for a lock wait.
///
/// On the web a timeout longer than a timer can wait (2^31 - 1 ms, about
/// 24.8 days) would fire at once: it is treated as no timeout (null).
/// Elsewhere [timeout] is returned unchanged.
Duration? lockWaitTimeout(Duration? timeout) {
  if (_isWeb && timeout != null && timeout > _webTimerMaxDuration) {
    return null;
  }
  return timeout;
}
