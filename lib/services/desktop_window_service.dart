import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 桌面端窗口能力封装。
///
/// 目前主要用于「置顶小窗」：Windows / macOS 通过原生 MethodChannel
/// 切换窗口的 topmost / floating 状态；桌面端其它能力仍使用 bitsdojo_window。
class DesktopWindowService {
  static const MethodChannel _channel =
      MethodChannel('com.moon_tv/desktop_window');

  static bool get isSupported =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS);

  static Future<bool> setAlwaysOnTop(bool enabled) async {
    if (!isSupported) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'setAlwaysOnTop',
        <String, dynamic>{'enabled': enabled},
      );
      return result ?? false;
    } on MissingPluginException {
      debugPrint('DesktopWindowService: setAlwaysOnTop 未实现');
      return false;
    } catch (e) {
      debugPrint('DesktopWindowService: setAlwaysOnTop 失败 $e');
      return false;
    }
  }

  static Future<bool> getAlwaysOnTop() async {
    if (!isSupported) return false;
    try {
      final result = await _channel.invokeMethod<bool>('getAlwaysOnTop');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
