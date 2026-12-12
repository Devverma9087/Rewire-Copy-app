import 'package:flutter/services.dart';

/// Bridge to the native Android parts (VPN blocker, widget, reminders, wallpaper).
class Native {
  static const _ch = MethodChannel('steadfast/native');

  static Future<T?> _call<T>(String m, [dynamic args]) async {
    try {
      return await _ch.invokeMethod<T>(m, args);
    } catch (_) {
      return null;
    }
  }

  /// Asks for VPN permission if needed and starts the blocker. Returns true if running.
  static Future<bool> startBlocker() async => (await _call<bool>('startBlocker')) ?? false;
  static Future<void> stopBlocker() => _call('stopBlocker');
  static Future<void> reloadBlocker() => _call('reloadBlocker');
  static Future<bool> blockerRunning() async => (await _call<bool>('blockerRunning')) ?? false;
  static Future<void> openVpnSettings() => _call('openVpnSettings');

  static Future<void> refreshWidget() => _call('refreshWidget');
  static Future<void> scheduleReminder() => _call('scheduleReminder');
  static Future<bool> requestNotifications() async => (await _call<bool>('requestNotifications')) ?? false;

  /// which: 1 = home screen, 2 = lock screen, 3 = both
  static Future<bool> setWallpaper(Uint8List png, int which) async =>
      (await _call<bool>('setWallpaper', {'png': png, 'which': which})) ?? false;

  static Future<void> share(String text) => _call('share', {'text': text});
}
