import 'dart:math';
import 'package:flutter/material.dart';

/// 圆形进度环 + 中心百分比文字（底部带说明小字）
///
/// 使用说明：
/// - 使用 `CustomPaint` 绘制，从 12 点方向顺时针填充，圆角端点；
/// - [value] 会被 `clamp(0.0, 1.0)`，传超范围值不会绘制异常；
/// - 整体为 Column（圆环 + 下方小字），高度约 `size + 17`；
/// - 仅当 [value] 或 [progressColor] 变化时才重绘（见 `_RingPainter.shouldRepaint`）。
///
/// 示例：
/// ```dart
/// RingProgress(
///   value: 0.2299,
///   label: '22.99%',
///   subLabel: '日完成率',
///   size: 72,
/// )
/// ```
class RingProgress extends StatelessWidget {
  /// 进度值，取值 0.0 ~ 1.0（超出会自动截断）
  final double value;

  /// 圆环内居中文字，如 "22.99%"
  final String label;

  /// 圆环下方小字，如 "日完成率"
  final String subLabel;

  /// 圆环直径（像素），默认 72；圆内文字字号按 `size * 0.155` 自适应
  final double size;

  /// 圆环线宽，默认 7
  final double strokeWidth;

  /// 底环（未完成部分）颜色，默认浅蓝 `0xFFB3E5FC`
  final Color trackColor;

  /// 进度环颜色，默认黄色 `0xFFFFF176`
  final Color progressColor;

  /// 圆环内文字颜色，默认 `0xFF37474F`
  final Color? centerTextColor;

  /// 圆环下方小字颜色，默认 `0xFF607D8B`
  final Color? subTextColor;

  /// 创建圆形进度环
  const RingProgress({
    super.key,
    required this.value,
    required this.label,
    required this.subLabel,
    this.size = 72,
    this.strokeWidth = 7,
    this.trackColor = const Color(0xFFB3E5FC),
    this.progressColor = const Color(0xFFFFF176), // 截图中用黄色高亮
    this.centerTextColor,
    this.subTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RingPainter(
              value: value.clamp(0.0, 1.0),
              trackColor: trackColor,
              progressColor: progressColor,
              strokeWidth: strokeWidth,
            ),
            child: Center(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: size * 0.155,
                  fontWeight: FontWeight.w700,
                  color: centerTextColor ?? const Color(0xFF37474F),
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),

        if (subLabel.isNotEmpty)
         ...[
           const SizedBox(height: 2),
           Text(
             subLabel,
             style: TextStyle(
               fontSize: 11,
               color: subTextColor ?? const Color(0xFF607D8B),
             ),
           ),
         ]
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  const _RingPainter({
    required this.value,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // track
    canvas.drawArc(
      rect,
      -pi / 2,
      2 * pi,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    // progress arc
    if (value > 0) {
      canvas.drawArc(
        rect,
        -pi / 2,
        2 * pi * value,
        false,
        Paint()
          ..color = progressColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.progressColor != progressColor;
}
