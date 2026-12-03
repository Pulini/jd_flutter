import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 波浪填充动画（液面效果），作为液体进度条的底层绘制单元
///
/// 使用说明：
/// - [value] 为液面高度比例（0.0 ~ 1.0），为 null 时按 0 处理；
/// - [color] 液体颜色；[direction] 波浪流动方向（横向/纵向）；
/// - 内部 `AnimationController` 以 2 秒循环往复，无需手动驱动；
/// - 一般由 `CircularProgress` / `LinearProgress` / `CustomProgress` 内部使用，不建议直接嵌入页面。
class Wave extends StatefulWidget {
  /// 填充比例 0.0 ~ 1.0（为 null 视为 0）
  final double? value;

  /// 液体颜色
  final Color color;

  /// 波浪流动方向
  final Axis direction;

  /// 创建波浪填充
  const Wave({
    super.key,
    required this.value,
    required this.color,
    required this.direction,
  });

  @override
  State<Wave> createState() => _WaveState();
}

/// 波浪动画状态：驱动 2 秒循环动画，把动画值传给裁剪器实现流动感
class _WaveState extends State<Wave> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _animationController.repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
      builder: (context, child) => ClipPath(
        clipper: _WaveClipper(
          animationValue: _animationController.value,
          value: widget.value,
          direction: widget.direction,
        ),
        child: Container(
          color: widget.color,
        ),
      ),
    );
  }
}

/// 波浪裁剪器：按 [value] 计算液面高度，并按 [animationValue] 与正弦曲线生成起伏波形
class _WaveClipper extends CustomClipper<Path> {
  final double animationValue;
  final double? value;
  final Axis direction;

  _WaveClipper({
    required this.animationValue,
    required this.value,
    required this.direction,
  });

  @override
  Path getClip(Size size) {
    if (direction == Axis.horizontal) {
      Path path = Path()
        ..addPolygon(_generateHorizontalWavePath(size), false)
        ..lineTo(0.0, size.height)
        ..lineTo(0.0, 0.0)
        ..close();
      return path;
    }

    Path path = Path()
      ..addPolygon(_generateVerticalWavePath(size), false)
      ..lineTo(size.width, size.height)
      ..lineTo(0.0, size.height)
      ..close();
    return path;
  }

  List<Offset> _generateHorizontalWavePath(Size size) {
    final waveList = <Offset>[];
    for (int i = -2; i <= size.height.toInt() + 2; i++) {
      final waveHeight = (size.width / 50);
      final dx = math.sin((animationValue * 360 - i) % 360 * (math.pi / 180)) *
              waveHeight +
          (size.width * value!);
      waveList.add(Offset(dx, i.toDouble()));
    }
    return waveList;
  }

  List<Offset> _generateVerticalWavePath(Size size) {
    final waveList = <Offset>[];
    for (int i = -2; i <= size.width.toInt() + 2; i++) {
      final waveHeight = (size.height / 50);
      final dy = math.sin((animationValue * 360 - i) % 360 * (math.pi / 180)) *
              waveHeight +
          (size.height - (size.height * value!));
      waveList.add(Offset(i.toDouble(), dy));
    }
    return waveList;
  }

  @override
  bool shouldReclip(_WaveClipper oldClipper) =>
      animationValue != oldClipper.animationValue;
}
