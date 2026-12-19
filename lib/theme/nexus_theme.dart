import 'package:flutter/material.dart';

/// Nexus 设计系统
/// 统一品牌配色、渐变、圆角与阴影，供播放器控件与全局界面复用。
/// 设计语言：深色影院级质感 + 靛蓝霓虹强调色 + 玻璃拟态。
class NexusTheme {
  NexusTheme._();

  // —— 品牌主色（靛蓝 → 青蓝霓虹）——
  static const Color primary = Color(0xFF5B8CFF);
  static const Color primaryDark = Color(0xFF3A5FD9);
  static const Color accent = Color(0xFF22D3EE);
  static const Color accentWarm = Color(0xFF8B7BFF);

  /// 品牌渐变（横向）
  static const LinearGradient brandGradient = LinearGradient(
    colors: [primary, accent],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// 品牌渐变（斜向，用于按钮/头像）
  static const LinearGradient brandGradientDiagonal = LinearGradient(
    colors: [accentWarm, primary, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // —— 播放器配色 ——
  static const Color playerScrimTop = Color(0xCC000000);
  static const Color playerScrimBottom = Color(0xE6000000);
  static const Color playerTrack = Color(0x52FFFFFF);
  static const Color playerTrackBuffered = Color(0x8CFFFFFF);
  static const Color playerGlass = Color(0x33FFFFFF);
  static const Color playerGlassStrong = Color(0x54FFFFFF);

  // —— 表面色 ——
  static const Color surfaceDark = Color(0xFF0E1016);
  static const Color surfaceDarkElevated = Color(0xFF171A23);
  static const Color surfaceLight = Color(0xFFF5F7FB);

  // —— 圆角 ——
  static const double radiusSm = 8.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 22.0;

  /// 玻璃拟态圆形按钮背景
  static BoxDecoration glassCircle({bool hovered = false}) {
    return BoxDecoration(
      shape: BoxShape.circle,
      color: hovered ? playerGlassStrong : playerGlass,
      border: Border.all(
        color: Colors.white.withValues(alpha: hovered ? 0.28 : 0.12),
        width: 1,
      ),
    );
  }

  /// 玻璃拟态圆角卡片
  static BoxDecoration glassCard({double radius = radiusMd}) {
    return BoxDecoration(
      color: const Color(0x2B141821),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withValues(alpha: 0.10), width: 1),
    );
  }
}
