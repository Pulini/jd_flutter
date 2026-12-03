import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// 平铺水印控件：把「单元水印」离屏绘制成图片后按 [repeat] 重复铺满父容器
///
/// 使用说明：
/// - 通过 [painter] 决定水印内容（见 [TextWaterMarkPainter]、[StaggerTextWaterMarkPainter]）；
/// - 单元水印只绘制一次并缓存为 `MemoryImage`，[painter] 变化（类型或 `shouldRepaint` 为 true）时才重绘并释放旧缓存；
/// - 内部按 `devicePixelRatio` 缩放绘制，避免高 DPI 屏水印模糊；
/// - 会撑满父容器（`SizedBox.expand`），一般套在 `Stack` 中并包一层 `IgnorePointer` 防止拦截手势。
///
/// 示例：
/// ```dart
/// IgnorePointer(
///   child: WaterMark(
///     painter: TextWaterMarkPainter(
///       text: '1001 张三',
///       rotate: -10,
///     ),
///   ),
/// )
/// ```
class WaterMark extends StatefulWidget {
  /// 创建水印控件
  const WaterMark({
    super.key,
    this.repeat = ImageRepeat.repeat,
    required this.painter,
  });

  /// 单元水印画笔，决定水印的文本/样式/间距
  final WaterMarkPainter painter;

  /// 单元水印的重复方式，默认 `ImageRepeat.repeat`（双向平铺）
  final ImageRepeat repeat;

  @override
  State<WaterMark> createState() => _WaterMarkState();
}

class _WaterMarkState extends State<WaterMark> {
  late Future<MemoryImage> _memoryImageFuture;

  @override
  void initState() {
    // 缓存的是promise
    _memoryImageFuture = _getWaterMarkImage();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: FutureBuilder(
        future: _memoryImageFuture,
        builder: (BuildContext context, AsyncSnapshot snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Container();
          } else {
            return DecoratedBox(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: snapshot.data,
                  repeat: widget.repeat,
                  alignment: Alignment.topLeft,
                  //很重要
                  scale: MediaQuery.of(context).devicePixelRatio,
                ),
              ),
            );
          }
        },
      ),
    );
  }

  @override
  void didUpdateWidget(WaterMark oldWidget) {
    // 如果画笔发生了变化（类型或者配置）则重新绘制水印
    if (widget.painter.runtimeType != oldWidget.painter.runtimeType ||
        widget.painter.shouldRepaint(oldWidget.painter)) {
      //先释放之前的缓存
      _memoryImageFuture.then((value) => value.evict());
      //重新绘制并缓存
      _memoryImageFuture = _getWaterMarkImage();
    }
    super.didUpdateWidget(oldWidget);
  }

  // 离屏绘制单元水印并将绘制结果保存为图片缓存起来
  Future<MemoryImage> _getWaterMarkImage() async {
    // 创建一个 Canvas 进行离屏绘制，细节和原理请查看本书后面关于Flutter绘制原理相关章节
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    // 绘制单元水印并获取其大小
    final size = widget.painter.paintUnit(
      canvas,
      MediaQuery.of(context).devicePixelRatio,
    );

    final picture = recorder.endRecording();
    //将单元水印导为图片并缓存起来
    final img = await picture.toImage(size.width.ceil(), size.height.ceil());
    picture.dispose();
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    final pngBytes = byteData!.buffer.asUint8List();
    return MemoryImage(pngBytes);
  }

  @override
  void dispose() {
    //释放图片缓存
    _memoryImageFuture.then((value) => value.evict());
    super.dispose();
  }
}

/// 水印画笔基类：定义「单元水印」的绘制规则
///
/// 使用说明：自定义水印需继承本类并实现 [paintUnit]，返回单元水印占据的尺寸，
/// 完整水印由该单元平铺而成；需要感知配置变化时重写 [shouldRepaint]。
abstract class WaterMarkPainter {
  /// 绘制一个「单元水印」，返回其占用尺寸
  ///
  /// [canvas] 离屏画布；[devicePixelRatio] 屏幕像素比，绘制时需按此放大以防水印模糊。
  Size paintUnit(Canvas canvas, double devicePixelRatio);

  /// 画笔配置是否发生变化（为 true 时重新生成水印图片），默认始终重绘
  bool shouldRepaint(covariant WaterMarkPainter oldPainter) => true;
}

/// 文本水印画笔：把一段文字按 [rotate] 旋转后作为单元水印
///
/// 使用说明：
/// - 传入参数即可，未传时使用默认值：`rotate=0`、`padding=EdgeInsets.all(10)`、文字 14 号浅灰半透明；
/// - [rotate] 单位为**角度**（-90 ~ 90），内部转弧度并按三角函数计算旋转后占位尺寸；
/// - 绘制时会按 `devicePixelRatio` 放大字号与间距，保证高 DPI 屏清晰；
/// - [text] 变化会触发 [shouldRepaint]，水印自动重绘。
///
/// 示例：
/// ```dart
/// TextWaterMarkPainter(
///   text: '1001 张三',
///   rotate: -10,
///   padding: const EdgeInsets.all(18),
///   textStyle: const TextStyle(color: Colors.black12),
/// )
/// ```
class TextWaterMarkPainter extends WaterMarkPainter {
  /// 创建文本水印画笔
  ///
  /// [text] 水印文字（必填）；[rotate] 旋转角度；[padding] 单元内边距；
  /// [textStyle] 文字样式；[textDirection] 文字方向。
  TextWaterMarkPainter(
      {Key? key,
      double? rotate,
      EdgeInsets? padding,
      TextStyle? textStyle,
      required this.text,
      this.textDirection = TextDirection.ltr})
      : assert(rotate == null || rotate >= -90 && rotate <= 90),
        rotate = rotate ?? 0,
        padding = padding ?? const EdgeInsets.all(10.0),
        textStyle = textStyle ??
            const TextStyle(
              color: Color.fromARGB(30, 0, 0, 0),
              fontSize: 14,
            );

  /// 文本旋转角度（度数，非弧度，取值 -90 ~ 90）
  double rotate;

  /// 文本样式
  TextStyle textStyle;

  /// 单元水印内边距
  EdgeInsets padding;

  /// 水印文字
  String text;

  /// 文字方向
  TextDirection textDirection;

  // @override
  // Size paintUnit(Canvas canvas, double devicePixelRatio) {
  //
  //   //构建文本段落
  //   final _textStyle = _handleTextStyle(textStyle, devicePixelRatio);
  //   final _padding = padding * devicePixelRatio;
  //
  //   final builder = ui.ParagraphBuilder(_textStyle.getParagraphStyle(
  //     textDirection: textDirection,
  //     textAlign: TextAlign.start,
  //     textScaleFactor: devicePixelRatio,
  //   ));
  //   //添加要绘制的文本及样式
  //   builder
  //     ..pushStyle(_textStyle.getTextStyle())
  //     ..addText(text);
  //
  //   //layout 后我们才能知道文本占用的空间
  //   ui.Paragraph paragraph = builder.build()
  //     ..layout(ui.ParagraphConstraints(width: double.infinity));
  //
  //   //文本占用的真实宽度
  //   final textWidth = paragraph.longestLine.ceilToDouble();
  //   //文本占用的真实高度
  //   final textHeight = paragraph.height;
  //
  //
  //   // 将弧度转化为度数
  //   final radians = math.pi * rotate / 180;
  //
  //   //通过三角函数计算旋转后的位置和size
  //   final orgSin = math.sin(radians);
  //   final sin = orgSin.abs();
  //   final cos = math.cos(radians).abs();
  //
  //   final width = textWidth * cos;
  //   final height = textWidth * sin;
  //   final adjustWidth = textHeight * sin;
  //   final adjustHeight = textHeight * cos;
  //
  //   if (orgSin >= 0) {
  //     canvas.translate(
  //       adjustWidth + _padding.left,
  //       _padding.top,
  //     );
  //   } else {
  //     canvas.translate(
  //       _padding.left,
  //       height + _padding.top,
  //     );
  //   }
  //   canvas.rotate(radians);
  //   // 绘制文本
  //   canvas.drawParagraph(paragraph, Offset.zero);
  //
  //   return Size(
  //     width + adjustWidth + _padding.horizontal,
  //     height + adjustHeight + _padding.vertical,
  //   );
  // }

  @override
  Size paintUnit(Canvas canvas, double devicePixelRatio) {
    //根据屏幕 devicePixelRatio 对文本样式中长度相关的一些值乘以devicePixelRatio
    //并依据旋转角度计算旋转后实际占用宽高，作为单元水印尺寸返回
    final ts = _handleTextStyle(devicePixelRatio);
    final pd = padding * devicePixelRatio;

    //构建文本画笔
    TextPainter painter = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.linear(devicePixelRatio),
    );
    //添加文本和样式
    painter.text = TextSpan(text: text, style: ts);
    //对文本进行布局
    painter.layout();

    //文本占用的真实宽度
    final textWidth = painter.width;
    //文本占用的真实高度
    final textHeight = painter.height;

    // 将弧度转化为度数
    final radians = math.pi * rotate / 180;

    //通过三角函数计算旋转后的位置和size
    final orgSin = math.sin(radians);
    final sin = orgSin.abs();
    final cos = math.cos(radians).abs();

    final width = textWidth * cos;
    final height = textWidth * sin;
    final adjustWidth = textHeight * sin;
    final adjustHeight = textHeight * cos;

    if (orgSin >= 0) {
      canvas.translate(
        adjustWidth + pd.left,
        pd.top,
      );
    } else {
      canvas.translate(
        pd.left,
        height + pd.top,
      );
    }
    canvas.rotate(radians);
    // 绘制文本
    painter.paint(canvas, Offset.zero);

    return Size(
      width + adjustWidth + pd.horizontal,
      height + adjustHeight + pd.vertical,
    );
  }

  TextStyle _handleTextStyle(double devicePixelRatio) {
    var style = textStyle;
    double scale(attr) => attr == null ? 1.0 : devicePixelRatio;
    return style.apply(
      decorationThicknessFactor: scale(style.decorationThickness),
      letterSpacingFactor: scale(style.letterSpacing),
      wordSpacingFactor: scale(style.wordSpacing),
      heightFactor: scale(style.height),
    );
  }

  @override
  bool shouldRepaint(TextWaterMarkPainter oldPainter) {
    return oldPainter.rotate != rotate ||
        oldPainter.text != text ||
        oldPainter.padding != padding ||
        oldPainter.textDirection != textDirection ||
        oldPainter.textStyle != textStyle;
  }
}

/// 交错文本水印画笔：组合两个文本水印形成错落效果
///
/// 使用说明：
/// - [text] 为第一个水印文本，[text2] 为第二个（不传时与 [text] 相同）；
/// - [staggerAxis] 决定第二个水印相对第一个的排布方向：`Axis.vertical` 上下交错、`Axis.horizontal` 左右交错；
/// - 通过 [padding1] 与 [padding2] 的差异制造错位感（[padding2] 默认 `EdgeInsets.all(30)`）；
/// - [rotate]、[textStyle]、[textDirection] 对两个文本同时生效。
///
/// 示例：
/// ```dart
/// StaggerTextWaterMarkPainter(
///   text: '内部资料',
///   text2: '禁止外传',
///   rotate: -20,
/// )
/// ```
class StaggerTextWaterMarkPainter extends WaterMarkPainter {
  /// 创建交错文本水印画笔
  ///
  /// 除 [text] 外均可选；[text2] 缺省等于 [text]。
  StaggerTextWaterMarkPainter({
    required this.text,
    String? text2,
    this.padding1,
    this.padding2 = const EdgeInsets.all(30),
    this.rotate,
    this.textStyle,
    this.staggerAxis = Axis.vertical,
    this.textDirection = TextDirection.ltr,
  }) : text2 = text2 ?? text;

  /// 第一个水印文本
  String text;

  /// 第二个水印文本
  String text2;

  /// 文本旋转角度（度数），为 null 时不旋转
  double? rotate;

  /// 文本样式，为 null 时使用默认浅灰样式
  TextStyle? textStyle;

  /// 第一个水印的内边距
  EdgeInsets? padding1;

  /// 第二个水印的内边距，与 [padding1] 不同才能形成错位
  EdgeInsets padding2;

  /// 第二个水印相对第一个的排布方向
  Axis staggerAxis;

  /// 文字方向
  TextDirection textDirection;

  @override
  Size paintUnit(Canvas canvas, double devicePixelRatio) {
    final TextWaterMarkPainter painter = TextWaterMarkPainter(
      text: text,
      padding: padding1,
      rotate: rotate ?? 0,
      textStyle: textStyle,
      textDirection: textDirection,
    );
    // 绘制第一个文本水印前保存画布状态，因为在绘制过程中可能会平移或旋转画布
    canvas.save();
    // 绘制第一个文本水印
    final size1 = painter.paintUnit(canvas, devicePixelRatio);
    // 绘制完毕后恢复画布状态。
    canvas.restore();
    // 确定交错方向
    bool vertical = staggerAxis == Axis.vertical;
    // 将Canvas 平移至第二个文本水印的起始绘制点
    canvas.translate(vertical ? 0 : size1.width, vertical ? size1.height : 0);
    // 设置第二个文本水印的 padding 和 text2
    painter
      ..padding = padding2
      ..text = text2;
    // 绘制第二个文本水印
    final size2 = painter.paintUnit(canvas, devicePixelRatio);
    // 返回两个文本水印所占用的总大小
    return Size(
      vertical ? math.max(size1.width, size2.width) : size1.width + size2.width,
      vertical
          ? size1.height + size2.height
          : math.max(size1.height, size2.height),
    );
  }

  @override
  bool shouldRepaint(StaggerTextWaterMarkPainter oldPainter) {
    return oldPainter.rotate != rotate ||
        oldPainter.text != text ||
        oldPainter.text2 != text2 ||
        oldPainter.staggerAxis != staggerAxis ||
        oldPainter.padding1 != padding1 ||
        oldPainter.padding2 != padding2 ||
        oldPainter.textDirection != textDirection ||
        oldPainter.textStyle != textStyle;
  }
}
