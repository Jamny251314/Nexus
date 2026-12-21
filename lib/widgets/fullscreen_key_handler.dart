import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:bitsdojo_window/bitsdojo_window.dart';
import 'dart:io' show Platform;

/// 桌面端 ESC 退出全屏的全局兜底处理器。
///
/// 通过 [HardwareKeyboard] 全局监听，即使播放器控制条焦点在全屏后丢失，
/// ESC 仍能退出全屏。F 键切换全屏仍由播放器控制条处理，避免重复触发。
///
/// 退出全屏后恢复 Windows 窗口，让自定义标题栏的最大化/最小化按钮重新可用。
///
/// 用法：在 StatefulWidget 中 with 此 mixin，initState 调用
/// [installFullscreenKeyHandler]，dispose 调用
/// [uninstallFullscreenKeyHandler]，并实现 [onEscapeFullscreen]。
mixin FullscreenKeyHandler<T extends StatefulWidget> on State<T> {
  // 缓存同一函数引用，保证 add/remove 使用相同实例。
  // 注意：本项目 Flutter 3.38 的 HardwareKeyboard.addHandler 签名为
  // bool Function(KeyEvent)，返回 true 表示已消费该按键。
  late final bool Function(KeyEvent event) _keyHandler = _handleKey;

  bool _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    if (event.logicalKey != LogicalKeyboardKey.escape) return false;
    if (onEscapeFullscreen()) {
      restoreWindowAfterFullscreen();
      return true;
    }
    return false;
  }

  /// 安装全局键盘监听，仅桌面端生效。返回是否安装。
  bool installFullscreenKeyHandler() {
    if (!Platform.isWindows && !Platform.isMacOS && !Platform.isLinux) {
      return false;
    }
    HardwareKeyboard.instance.addHandler(_keyHandler);
    return true;
  }

  void uninstallFullscreenKeyHandler() {
    HardwareKeyboard.instance.removeHandler(_keyHandler);
  }

  /// ESC：子类执行退出全屏，返回 true 表示已处理。
  bool onEscapeFullscreen();

  /// 退出全屏后确保窗口可见，使自定义标题栏的最大化/最小化按钮重新可用。
  /// media_kit 的 exitFullscreen 会自行恢复窗口尺寸，这里只做兜底显示，
  /// 不调用 maximizeOrRestore（避免与 media_kit 的尺寸恢复相互抵消）。
  void restoreWindowAfterFullscreen() {
    if (!Platform.isWindows) return;
    try {
      appWindow.show();
    } catch (e) {
      debugPrint('恢复窗口失败: $e');
    }
  }
}
