import '../common.dart';
import '../models/platform_model.dart';

/// The Android side of [AppLock].
class PhoneLock {
  static const _option = 'mydesk-app-lock';

  /// False when the phone itself has no PIN, pattern or fingerprint.
  static Future<bool> isAvailable() async =>
      await gFFI.invokeMethod('mydesk_lock_available') == true;

  static bool get wanted => bind.mainGetLocalOption(key: _option) != 'N';

  static Future<bool> isOn() async => wanted && await isAvailable();

  static Future<bool> ask() async =>
      await gFFI.invokeMethod('mydesk_unlock') == true;

  /// Turning the lock off needs the same proof as opening it.
  static Future<bool> set(bool on) async {
    if (!on && !await ask()) return false;
    await bind.mainSetLocalOption(key: _option, value: on ? '' : 'N');
    return true;
  }
}
