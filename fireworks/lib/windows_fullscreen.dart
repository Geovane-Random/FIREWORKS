import 'dart:io' show Platform;
import 'package:window_manager/window_manager.dart';

class WindowsFullscreen {
  static bool _initialized = false;

  static bool get isSupported => Platform.isWindows;

  static Future<void> ensureInitialized() async {
    if (!isSupported || _initialized) return;
    await windowManager.ensureInitialized();
    _initialized = true;
  }

  static Future<bool> setFullscreen(bool enabled) async {
    if (!isSupported) return false;
    await ensureInitialized();
    await windowManager.setFullScreen(enabled);
    return enabled;
  }
}
