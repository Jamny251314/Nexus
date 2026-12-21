import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/nexus_theme.dart';

/// Nexus 品牌加载动画（三端统一）。
///
/// 视觉结构：旋转品牌渐变环 + 呼吸徽标 + NEXUS 渐变文字 + 阶段进度条 + 加载文案。
/// 「正在获取视频源」与「视频加载中」、PC / 平板 / 手机三端全部复用本组件，
/// 只通过 [scale] 与 [progress] / [message] 区分场景，避免多套动画样式不一致。
class NexusLoadingView extends StatefulWidget {
  /// 加载阶段文案，例如「正在搜索播放源...」「视频加载中...」。
  final String message;

  /// 阶段进度 0.0~1.0；为 null 时不显示进度条。
  final double? progress;

  /// 底部辅助说明（可选）。
  final String? subtitle;

  /// 外部动画控制器（复用页面已有的 controller）；为空时内部自建并自动 repeat。
  final AnimationController? animationController;

  /// 背景色，默认纯黑；播放器内浮层可传半透明黑。
  final Color backgroundColor;

  /// 整体缩放：电脑端 1.0，平板 0.85，手机 0.7。
  final double scale;

  const NexusLoadingView({
    super.key,
    this.message = '正在加载...',
    this.progress,
    this.subtitle,
    this.animationController,
    this.backgroundColor = Colors.black,
    this.scale = 1.0,
  });

  @override
  State<NexusLoadingView> createState() => _NexusLoadingViewState();
}

class _NexusLoadingViewState extends State<NexusLoadingView>
    with SingleTickerProviderStateMixin {
  AnimationController? _internalController;

  AnimationController get _controller =>
      widget.animationController ?? _internalController!;

  @override
  void initState() {
    super.initState();
    // 没有外部控制器时自行驱动动画，保证任意调用方都能直接使用。
    if (widget.animationController == null) {
      _internalController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1800),
      )..repeat();
    }
  }

  @override
  void didUpdateWidget(NexusLoadingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animationController != widget.animationController) {
      if (widget.animationController == null &&
          _internalController == null) {
        _internalController = AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1800),
        )..repeat();
      } else if (widget.animationController != null &&
          _internalController != null) {
        _internalController!.dispose();
        _internalController = null;
      }
      setState(() {});
    }
  }

  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final progress = widget.progress?.clamp(0.0, 1.0);

    return Container(
      color: widget.backgroundColor,
      width: double.infinity,
      height: double.infinity,
      child: Center(
        child: Transform.scale(
          scale: widget.scale,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 品牌渐变环 + 中心徽标
              Stack(
                alignment: Alignment.center,
                children: [
                  RotationTransition(
                    turns: _controller,
                    child: SizedBox(
                      width: 108,
                      height: 108,
                      child: CustomPaint(
                        painter: _BrandRingPainter(
                          trackColor: NexusTheme.primary.withValues(alpha: 0.18),
                        ),
                      ),
                    ),
                  ),
                  ScaleTransition(
                    scale: Tween<double>(begin: 0.92, end: 1.08).animate(
                      CurvedAnimation(
                        parent: _controller,
                        curve: Curves.easeInOut,
                      ),
                    ),
                    child: Image.asset(
                      'assets/images/nexus_emblem.png',
                      width: 62,
                      height: 62,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.play_circle_filled,
                        color: NexusTheme.accent,
                        size: 62,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              // NEXUS 品牌文字（渐变）
              ShaderMask(
                shaderCallback: (bounds) =>
                    NexusTheme.brandGradient.createShader(bounds),
                child: const Text(
                  'NEXUS',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 6,
                    color: Colors.white,
                  ),
                ),
              ),
              // 阶段进度条（页面级「正在获取视频源」场景）
              if (progress != null) ...[
                const SizedBox(height: 28),
                Container(
                  width: 200,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.grey[700]
                        : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: NexusTheme.brandGradient,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return Text(
                    widget.message,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1,
                      color: Colors.white
                          .withValues(alpha: 0.45 + _controller.value * 0.5),
                    ),
                  );
                },
              ),
              if (widget.subtitle != null) ...[
                const SizedBox(height: 7),
                Text(
                  widget.subtitle!,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white.withValues(alpha: 0.35),
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 品牌渐变环绘制：底层暗色轨道 + 上层渐变弧（靛蓝 → 青蓝霓虹）。
class _BrandRingPainter extends CustomPainter {
  final Color trackColor;

  const _BrandRingPainter({required this.trackColor});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = math.min(size.width, size.height) / 2 - 1.5;
    final arcRect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(center, radius, track);

    final gradient = const SweepGradient(
      colors: [
        Colors.transparent,
        Colors.transparent,
        NexusTheme.primary,
        NexusTheme.accent,
      ],
      stops: [0.0, 0.58, 0.82, 1.0],
    );
    final arcPaint = Paint()
      ..shader = gradient.createShader(arcRect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    // 画出约 42% 圆周的渐变弧，配合外层旋转形成品牌环动画
    canvas.drawArc(arcRect, -math.pi / 2, math.pi * 0.84, false, arcPaint);
  }

  @override
  bool shouldRepaint(_BrandRingPainter oldDelegate) =>
      oldDelegate.trackColor != trackColor;
}
