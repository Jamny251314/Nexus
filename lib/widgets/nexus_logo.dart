import 'package:flutter/material.dart';

/// Nexus 品牌标识 —— 使用官方透明 Logo 图片（徽章 + NEXUS 文字 + 副标题）。
///
/// 用于登录页与顶栏。可通过 [compact] 切换为仅徽章版本。
class NexusLogo extends StatelessWidget {
  /// 标识宽度。完整版包含文字，徽章版为正方形。
  final double size;

  /// 是否使用紧凑的纯徽章版本（适合顶栏等小尺寸场景）。
  final bool compact;

  /// 兼容旧调用：旧版 fontSize 参数，映射为 Logo 宽度。
  final double? fontSize;

  const NexusLogo({
    super.key,
    this.size = 220,
    this.compact = false,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final double width = fontSize ?? size;
    final String asset = compact
        ? 'assets/images/nexus_emblem.png'
        : 'assets/images/nexus_logo_full.png';

    return Image.asset(
      asset,
      width: width,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (context, error, stackTrace) => const Icon(
        Icons.hexagon,
        color: Colors.white,
        size: 40,
      ),
    );
  }
}
