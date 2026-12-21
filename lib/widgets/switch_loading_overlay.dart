import 'package:flutter/material.dart';
import '../utils/device_utils.dart';
import 'nexus_loading_view.dart';

/// 切换播放源/集数时的加载蒙版组件。
///
/// 与「正在获取视频源」页面加载蒙版共用 [NexusLoadingView] 品牌动画，
/// 保证 PC / 平板 / 手机三端加载画面完全一致。
class SwitchLoadingOverlay extends StatelessWidget {
  final bool isVisible;
  final String message;
  final AnimationController animationController;
  final VoidCallback? onBackPressed;

  const SwitchLoadingOverlay({
    super.key,
    required this.isVisible,
    required this.message,
    required this.animationController,
    this.onBackPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVisible) return const SizedBox.shrink();

    return Positioned.fill(
      child: Stack(
        children: [
          // 三端统一的 Nexus 品牌加载动画
          NexusLoadingView(
            message: message,
            animationController: animationController,
            backgroundColor: Colors.black,
            scale: DeviceUtils.isPC() ? 1.0 : 0.72,
          ),
          // 左上角返回按钮
          if (onBackPressed != null)
            Positioned(
              top: 4,
              left: 8.0,
              child: DeviceUtils.isPC()
                  ? _HoverBackButton(
                      onTap: onBackPressed!,
                      iconColor: Colors.white,
                    )
                  : GestureDetector(
                      onTap: onBackPressed,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}

/// 带 hover 效果的返回按钮（PC 端专用）
class _HoverBackButton extends StatefulWidget {
  final VoidCallback onTap;
  final Color iconColor;

  const _HoverBackButton({
    required this.onTap,
    required this.iconColor,
  });

  @override
  State<_HoverBackButton> createState() => _HoverBackButtonState();
}

class _HoverBackButtonState extends State<_HoverBackButton> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: _isHovering
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey.withValues(alpha: 0.5),
                )
              : null,
          child: Icon(
            Icons.arrow_back,
            color: widget.iconColor,
            size: 20,
          ),
        ),
      ),
    );
  }
}
