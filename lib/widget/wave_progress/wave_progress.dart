import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:jd_flutter/widget/wave_progress/wave.dart';

const double _twoPi = math.pi * 2.0;
const double _epsilon = .001;
const double _sweep = _twoPi - _epsilon;

/// 圆形液体进度（水位波浪填充的圆形容器）
///
/// 使用说明：
/// - [value] 为水位比例 0.0 ~ 1.0，默认 0.5；
/// - [borderWidth] 与 [borderColor] 必须同时设置或同时不设置，否则构造时抛 `ArgumentError`；
/// - [center] 可放进度文字或图标（居中覆盖在水面上）；
/// - 尺寸由父容器决定（`SizedBox`/`AspectRatio` 包裹使用）；
/// - [backgroundColor] 缺省取 `scaffoldBackgroundColor`，[valueColor] 缺省取主题主色。
///
/// 示例：
/// ```dart
/// SizedBox(
///   width: 120,
///   height: 120,
///   child: CircularProgress(
///     value: 0.7,
///     borderWidth: 3,
///     borderColor: Colors.blue,
///     center: const Text('70%'),
///   ),
/// )
/// ```
class CircularProgress extends ProgressIndicator {
  /// 边框宽度（需同时设置 [borderColor]）
  final double? borderWidth;

  /// 边框颜色（需同时设置 [borderWidth]）
  final Color? borderColor;

  /// 圆心处显示的内容（如进度文字）
  final Widget? center;

  /// 液体波浪方向，默认纵向
  final Axis direction;

  /// 创建圆形液体进度
  CircularProgress({
    super.key,
    double super.value = 0.5,
    super.backgroundColor,
    Animation<Color>? super.valueColor,
    this.borderWidth,
    this.borderColor,
    this.center,
    this.direction = Axis.vertical,
  }) {
    if (borderWidth != null && borderColor == null ||
        borderColor != null && borderWidth == null) {
      throw ArgumentError('borderWidth and borderColor should both be set.');
    }
  }

  Color _getBackgroundColor(BuildContext context) =>
      backgroundColor ?? Theme.of(context).scaffoldBackgroundColor;

  Color _getValueColor(BuildContext context) =>
      valueColor?.value ?? Theme.of(context).primaryColor;

  @override
  State<StatefulWidget> createState() =>
      _LiquidCircularProgressIndicatorState();
}

/// 圆形液体进度状态：组合裁剪、背景绘制、边框绘制与 [Wave] 波浪层
class _LiquidCircularProgressIndicatorState
    extends State<CircularProgress> {
  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _CircleClipper(),
      child: CustomPaint(
        painter: _CirclePainter(
          color: widget._getBackgroundColor(context),
        ),
        foregroundPainter: _CircleBorderPainter(
          color: widget.borderColor,
          width: widget.borderWidth,
        ),
        child: Stack(
          children: [
            Wave(
              value: widget.value,
              color: widget._getValueColor(context),
              direction: widget.direction,
            ),
            if (widget.center != null) Center(child: widget.center),
          ],
        ),
      ),
    );
  }
}

/// 圆形进度背景画笔：填充未被液体覆盖部分的底色
class _CirclePainter extends CustomPainter {
  final Color color;

  _CirclePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.drawArc(Offset.zero & size, 0, _sweep, false, paint);
  }

  @override
  bool shouldRepaint(_CirclePainter oldDelegate) => color != oldDelegate.color;
}

/// 圆形进度边框画笔：按 [width]/[color] 描边
class _CircleBorderPainter extends CustomPainter {
  final Color? color;
  final double? width;

  _CircleBorderPainter({this.color, this.width});

  @override
  void paint(Canvas canvas, Size size) {
    if (color == null || width == null) {
      return;
    }

    final borderPaint = Paint()
      ..color = color!
      ..style = PaintingStyle.stroke
      ..strokeWidth = width!;
    final newSize = Size(size.width - width!, size.height - width!);
    canvas.drawArc(
        Offset(width! / 2, width! / 2) & newSize, 0, _sweep, false, borderPaint);
  }

  @override
  bool shouldRepaint(_CircleBorderPainter oldDelegate) =>
      color != oldDelegate.color || width != oldDelegate.width;
}

/// 圆形裁剪器：把绘制内容裁成正圆
class _CircleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()..addArc(Offset.zero & size, 0, _sweep);
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}


/// 自定义形状的液体进度（按传入 Path 裁剪，如瓶体、心形等任意轮廓）
///
/// 使用说明：
/// - [shapePath] 必填，控件尺寸由该 Path 的边界（`getBounds()`）决定；
/// - [direction] 必填，控制液体流动方向；
/// - [center] 可放居中文字/图标；
/// - [value] 为水位比例 0.0 ~ 1.0，默认 0.5。
///
/// 示例：
/// ```dart
/// CustomProgress(
///   value: 0.6,
///   direction: Axis.vertical,
///   shapePath: Path()..addOval(Rect.fromCircle(center: const Offset(60, 60), radius: 50)),
/// )
/// ```
class CustomProgress extends ProgressIndicator {
  /// 中心显示内容
  final Widget? center;

  /// 液体波浪方向
  final Axis direction;

  /// 控件轮廓路径，同时决定控件尺寸
  final Path shapePath;

  /// 创建自定义形状液体进度
  const CustomProgress({
    super.key,
    double super.value = 0.5,
    super.backgroundColor,
    Animation<Color>? super.valueColor,
    this.center,
    required this.direction,
    required this.shapePath,
  });

  Color _getBackgroundColor(BuildContext context) =>
      backgroundColor ?? Theme.of(context).scaffoldBackgroundColor;

  Color _getValueColor(BuildContext context) =>
      valueColor?.value ?? Theme.of(context).primaryColor;

  @override
  State<StatefulWidget> createState() => _LiquidCustomProgressIndicatorState();
}

/// 自定义形状液体进度状态：按 Path 尺寸/裁剪组合 [Wave] 波浪层
class _LiquidCustomProgressIndicatorState
    extends State<CustomProgress> {
  @override
  Widget build(BuildContext context) {
    final pathBounds = widget.shapePath.getBounds();
    return SizedBox(
      width: pathBounds.width + pathBounds.left,
      height: pathBounds.height + pathBounds.top,
      child: ClipPath(
        clipper: _CustomPathClipper(
          path: widget.shapePath,
        ),
        child: CustomPaint(
          painter: _CustomPathPainter(
            color: widget._getBackgroundColor(context),
            path: widget.shapePath,
          ),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                left: pathBounds.left,
                top: pathBounds.top,
                child: Wave(
                  value: widget.value,
                  color: widget._getValueColor(context),
                  direction: widget.direction,
                ),
              ),
              if (widget.center != null) Center(child: widget.center),
            ],
          ),
        ),
      ),
    );
  }
}

/// 自定义形状背景画笔：按 Path 填充底色
class _CustomPathPainter extends CustomPainter {
  final Color color;
  final Path path;

  _CustomPathPainter({required this.color, required this.path});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CustomPathPainter oldDelegate) =>
      color != oldDelegate.color || path != oldDelegate.path;
}

/// 自定义形状裁剪器：直接用传入的 Path 作为裁剪区域
class _CustomPathClipper extends CustomClipper<Path> {
  final Path path;

  _CustomPathClipper({required this.path});

  @override
  Path getClip(Size size) {
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}


/// 条形液体进度（波浪从左/右侧推进，可带圆角与边框）
///
/// 使用说明：
/// - [value] 为进度比例 0.0 ~ 1.0，默认 0.5；
/// - [borderWidth] 与 [borderColor] 必须同时设置，否则构造时抛 `ArgumentError`；
/// - [borderRadius] 控制四角圆角半径；
/// - [center] 可放居中文字（如百分比）；
/// - [direction] 默认横向，表示液体推进方向。
///
/// 示例：
/// ```dart
/// SizedBox(
///   width: 200,
///   height: 30,
///   child: LinearProgress(value: 0.4, borderRadius: 15, center: const Text('40%')),
/// )
/// ```
class LinearProgress extends ProgressIndicator {
  /// 边框宽度（需同时设置 [borderColor]）
  final double? borderWidth;

  /// 边框颜色（需同时设置 [borderWidth]）
  final Color? borderColor;

  /// 边框圆角半径
  final double? borderRadius;

  /// 中心显示内容
  final Widget? center;

  /// 液体推进方向，默认横向
  final Axis direction;

  /// 创建条形液体进度
  LinearProgress({
    super.key,
    double super.value = 0.5,
    super.backgroundColor,
    Animation<Color>? super.valueColor,
    this.borderWidth,
    this.borderColor,
    this.borderRadius,
    this.center,
    this.direction = Axis.horizontal,
  }) {
    if (borderWidth != null && borderColor == null ||
        borderColor != null && borderWidth == null) {
      throw ArgumentError('borderWidth and borderColor should both be set.');
    }
  }

  Color _getBackgroundColor(BuildContext context) =>
      backgroundColor ?? Theme.of(context).scaffoldBackgroundColor;

  Color _getValueColor(BuildContext context) =>
      valueColor?.value ?? Theme.of(context).primaryColor;

  @override
  State<StatefulWidget> createState() => _LiquidLinearProgressIndicatorState();
}

/// 条形液体进度状态：组合圆角裁剪、背景、边框与 [Wave] 波浪层
class _LiquidLinearProgressIndicatorState
    extends State<LinearProgress> {
  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _LinearClipper(
        radius: widget.borderRadius,
      ),
      child: CustomPaint(
        painter: _LinearPainter(
          color: widget._getBackgroundColor(context),
          radius: widget.borderRadius ?? 0,
        ),
        foregroundPainter: _LinearBorderPainter(
          color: widget.borderColor ?? Colors.black,
          width: widget.borderWidth ?? 0,
          radius: widget.borderRadius ?? 0,
        ),
        child: Stack(
          children: <Widget>[
            Wave(
              value: widget.value,
              color: widget._getValueColor(context),
              direction: widget.direction,
            ),
            if (widget.center != null) Center(child: widget.center),
          ],
        ),
      ),
    );
  }
}

/// 条形进度背景画笔：绘制圆角矩形底色
class _LinearPainter extends CustomPainter {
  final Color color;
  final double radius;

  _LinearPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(radius),
        ),
        paint);
  }

  @override
  bool shouldRepaint(_LinearPainter oldDelegate) => color != oldDelegate.color;
}

/// 条形进度边框画笔：按 [width]/[color]/圆角描边
class _LinearBorderPainter extends CustomPainter {
  final Color color;
  final double width;
  final double radius;

  _LinearBorderPainter({
    required this.color,
    required this.width,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    final alteredRadius = radius;
    canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
              width / 2, width / 2, size.width - width, size.height - width),
          Radius.circular(alteredRadius - width),
        ),
        paint);
  }

  @override
  bool shouldRepaint(_LinearBorderPainter oldDelegate) =>
      color != oldDelegate.color ||
          width != oldDelegate.width ||
          radius != oldDelegate.radius;
}

/// 条形裁剪器：按圆角矩形裁剪绘制区域
class _LinearClipper extends CustomClipper<Path> {
  final double? radius;

  _LinearClipper({required this.radius});

  @override
  Path getClip(Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(radius ?? 0),
        ),
      );
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}