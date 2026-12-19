import 'package:flutter/material.dart';
import '../theme/nexus_theme.dart';
import '../utils/font_utils.dart';

/// Nexus 品牌标识：渐变文字 + 发光圆点，可用于登录页与顶栏。
class NexusLogo extends StatelessWidget {
  final double fontSize;
  final FontWeight fontWeight;
  final double letterSpacing;
  final bool showDot;

  const NexusLogo({
    super.key,
    this.fontSize = 42,
    this.fontWeight = FontWeight.w700,
    this.letterSpacing = 1.0,
    this.showDot = true,
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = FontUtils.sourceCodePro(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: Colors.white,
      letterSpacing: letterSpacing,
    );

    final text = ShaderMask(
      shaderCallback: (bounds) => NexusTheme.brandGradientDiagonal.createShader(bounds),
      child: Text('Nexus', style: textStyle),
    );

    if (!showDot) return text;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        text,
        SizedBox(width: fontSize * 0.14),
        Container(
          width: fontSize * 0.16,
          height: fontSize * 0.16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: NexusTheme.brandGradient,
            boxShadow: [
              BoxShadow(
                color: NexusTheme.accent.withValues(alpha: 0.7),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
