import 'dart:convert';
import 'dart:ui' as ui;

import 'package:collection/collection.dart';
import 'package:fast_gbk/fast_gbk.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:jd_flutter/utils/extension_util.dart';

import '../web_api.dart';

//dpi
const _dpi = 8;

//半dpi
const _halfDpi = 4;

//设置打印参数
//[width] 纸宽
//[height] 纸高
//[speed] 打印速度  1.0 1.5 2 3 4 6 8 10
//[density] 打印浓度  0~15
//[sensor] 感应器类型  0:垂直間距感測器(gap sensor) 1:黑標感測器(black mark )
//[sensorDistance] 感应器距离
//[sensorOffset] 感应器偏移
Uint8List _tscSetup(
  int width,
  int height, {
  int speed = 4,
  int density = 6,
  int sensor = 0,
  int sensorDistance = 2,
  int sensorOffset = 0,
}) {
  String message;
  String size = 'SIZE $width mm, $height mm';
  String speedValue = 'SPEED $speed';
  String densityValue = 'DENSITY $density';
  String sensorValue = '';
  if (sensor == 0) {
    sensorValue = 'GAP $sensorDistance mm, $sensorOffset mm';
  } else if (sensor == 1) {
    sensorValue = 'BLINE $sensorDistance mm, $sensorOffset mm';
  }
  // 撕纸/裁刀的最终模式由 _tscEndMode 统一下发，这里不再重复设置
  message = '$size\r\n$speedValue\r\n$densityValue\r\n$sensorValue\r\n';
  return utf8.encode(message);
}

// 清空缓冲区
Uint8List _tscClearBuffer() => utf8.encode('CLS\r\n');

// 打印指令
// [quantity] 打印次数
// [copy]  复制次数
Uint8List _tscPrint({int quantity = 1, int copy = 1}) =>
    utf8.encode('PRINT $quantity, $copy\r\n');

// 结束模式指令（放在 PRINT 之前下发）：
// [isCutter] true  -> 裁刀机型，打印完自动裁断（SET CUTTER 1），无需走纸；
//             false -> 非裁刀机型，打印完走到撕标位方便手撕（SET TEAR ON）。
// TSC 中 CUTTER 与 TEAR 互斥，二者只需下发其一即可切换模式。
Uint8List _tscEndMode(bool isCutter) =>
    utf8.encode(isCutter ? 'SET CUTTER 1\r\n' : 'SET TEAR ON\r\n');

// 矩形
// [sx] 左上角x坐标
// [sy] 左上角y坐标
// [ex] 右下角x坐标
// [ey] 右下角y坐标
// [crude] 粗细
Uint8List _tscBox(int sx, int sy, int ex, int ey, {int? crude = 4}) =>
    utf8.encode('BOX $sx,$sy,$ex,$ey,$crude\n');

//圆形
//[x] x坐标
//[y] y坐标
//[diameter] 直径
//[thickness] 粗细
// ignore: unused_element
Uint8List _tscCircle(int x, int y, int diameter, int thickness) =>
    utf8.encode('CIRCLE $x,$y,$diameter,$thickness\r\n');

// 线
//[x] 左上角x坐标
//[y] 左上角y坐标
//[width] 线宽
//[height] 线高
Uint8List _tscLine(int x, int y, int width, int height) =>
    utf8.encode('BAR $x,$y,$width,$height\r\n');

//二维码
//[x] 左上角x坐标
//[y] 左上角y坐标
//[eccLevel] 纠错等级
//[cellWidth] 单元格宽度
//[mode] 编码模式
//[rotation] 旋转角度
//[version] 版本
//[mask] 掩码
//[content] 内容
Uint8List _tscQrCode(
  int x,
  int y,
  String content, {
  String ecc = 'H',
  String cell = '4',
  String mode = 'A',
  String rotation = '0',
  String version = 'M2',
  String mask = 'S7',
}) =>
    utf8.encode(
        'QRCODE $x,$y,$ecc,$cell,$mode,$rotation,$version,$mask,"$content"\r\n');

// 打印条形码
//[x] X坐标
//[y] Y坐标
//[content] 内容
//[sym] 条码类型，默认为"UCC128CCA"
//[rotate] 旋转角度，默认为0，范围0 - 270
//[moduleWidth] 模组宽度，默认为2，范围1 - 10
//[sepHt] 分隔符高度，默认为2，可选1或2
//[segWidth] UCC/EAN-128的高度，默认为35，单位DOT，范围1-500可选
// ignore: unused_element
Uint8List _tscBarCode(
  int x,
  int y,
  String content, {
  String sym = 'UCC128CCA',
  String rotate = '0',
  String moduleWidth = '2',
  String sepHt = '2',
  String segWidth = '35',
}) =>
    utf8.encode(
        'RSS $x,$y,"$sym",$rotate,$moduleWidth,$sepHt,$segWidth,"$content"\r\n');

//文本
//[x] 左上角x坐标
//[y] 左上角y坐标
//[font] 字体
//[rotation] 旋转角度
//[xMultiplication] x方向放大倍数
//[yMultiplication] y方向放大倍数
//[string] 文本
// ignore: unused_element
List<int> _tscText(
  int x,
  int y,
  String fontSize,
  int rotation,
  int xMultiplication,
  int yMultiplication,
  String text,
) =>
    gbk.encode(
        'TEXT $x,$y,"$fontSize",$rotation,$xMultiplication,$yMultiplication,"$text"\r\n');

//图片文本
//[xAxis] 左上角x坐标
//[yAxis] 左上角y坐标
//[fontSize] 字体大小
//[text] 文本内容
Future<Uint8List> _tscBitmapText(
  int xAxis,
  int yAxis,
  double fontSize,
  String text, {
  bool isBold = true,
}) async {
  var recorder = ui.PictureRecorder();
  var canvas = Canvas(recorder);
  var tp = TextPainter()
    ..text = TextSpan(
      text: text,
      style: TextStyle(
        color: Colors.black,
        fontSize: fontSize,
        fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      ),
    )
    ..textDirection = TextDirection.ltr
    ..layout();

  // 绘制矩形框，在文字绘制前可通过textPainter.width和textPainter.height来获取文字绘制的尺寸
  canvas.drawRect(
    Rect.fromLTWH(0, 0, tp.width, tp.height),
    Paint()..color = Colors.white,
  );

  // 绘制文字
  tp.paint(canvas, const Offset(0, 0));

  //生成uiImage
  final uiImage = await recorder
      .endRecording()
      .toImage(tp.width.toInt(), tp.height.toInt());

  //获取图像byte数据
  var byte = await uiImage.toByteData(format: ui.ImageByteFormat.png);

  //创建图像处理器
  var image = img.decodeImage(byte!.buffer.asUint8List())!;

  //创建一个灰阶图，大小与原图相同
  var grayImage = img.Image(width: image.width, height: image.height);

  //设置灰阶阈值
  const int threshold = 127;

  // 遍历图像的每个像素
  for (int y = 0; y < image.height; y++) {
    for (int x = 0; x < image.width; x++) {
      // 获取当前像素的RGBA值
      final pixel = image.getPixel(x, y);

      // 计算灰度值
      var gray = (pixel.r * 0.3 + pixel.g * 0.59 + pixel.b * 0.11).round();

      // 将灰阶图二值化
      var newPixel = gray > threshold
          ? img.ColorRgba8(255, 255, 255, 255) // 白色
          : img.ColorRgba8(0, 0, 0, 255); // 黑色

      // 设置二值化后的图像的像素
      grayImage.setPixel(x, y, newPixel);
    }
  }

  //二值图位宽
  var widthByte = (grayImage.width + 7) ~/ 8;

  var width = grayImage.width;
  var height = grayImage.height;

  //二值图数据
  Uint8List stream = Uint8List(widthByte * height);

  //初始化二值图数据
  for (int i = 0; i < height * widthByte; ++i) {
    stream[i] = -1;
  }

  //遍历二值图，转换成tsc打印机可识别的数据
  for (int y = 0; y < height; ++y) {
    for (int x = 0; x < width; ++x) {
      var pixelColor = grayImage.getPixel(x, y);
      var red = pixelColor.r;
      var green = pixelColor.g;
      var blue = pixelColor.b;
      var total = (red + green + blue) / 3;
      // 像素为黑色时，将二值图数据置为1
      if (total == 0) {
        //找到二值图数据在stream中的索引
        int byteIndex = y * ((width + 7) ~/ 8) + x ~/ 8;
        // 找到二值图数据在stream中的位掩码
        int targetBitMask = (128 >> (x % 8)).toInt();
        // 将二值图数据置为1
        stream[byteIndex] ^= targetBitMask;
      }
    }
  }

  return Uint8List.fromList(List.from(
    utf8.encode('BITMAP $xAxis,$yAxis,${(tp.width + 7) ~/ 8},${tp.height},0,'),
  )
    ..addAll(stream)
    ..addAll(utf8.encode('\r\n')));
}

Future<Uint8List> _tscBitmap(
  int xAxis,
  int yAxis,
  Uint8List bitmapData,
) async {
  // 1. 将原始位图转换为灰度图像
  img.Image grayBitmap = img.grayscale(img.decodeImage(bitmapData)!);

  // 2. 将灰度图像转换为二值图像
  img.Image binaryBitmap = img.copyResize(grayBitmap,
      width: grayBitmap.width, height: grayBitmap.height);

  // 手动进行二值化处理
  const threshold = 127;
  for (int y = 0; y < binaryBitmap.height; y++) {
    for (int x = 0; x < binaryBitmap.width; x++) {
      final pixel = binaryBitmap.getPixel(x, y);
      final grayValue = (pixel.r + pixel.g + pixel.b) / 3;
      final newValue = grayValue > threshold
          ? img.ColorRgb8(255, 255, 255) // 白色
          : img.ColorRgb8(0, 0, 0); // 黑色
      binaryBitmap.setPixel(x, y, newValue);
    }
  }

  // 3. 构建命令字符串
  String pictureWidth = ((binaryBitmap.width + 7) ~/ 8).toString();
  String pictureHeight = binaryBitmap.height.toString();
  String mode = "0"; // 模式固定为0
  String command = "BITMAP $xAxis,$yAxis,$pictureWidth,$pictureHeight,$mode,";

  // 4. 创建字节流
  int widthBytes = (binaryBitmap.width + 7) ~/ 8;
  int width = binaryBitmap.width;
  int height = binaryBitmap.height;

  Uint8List stream = Uint8List(widthBytes * height);

  // 初始化字节流，默认值为0xFF (全1，表示白色)
  for (int i = 0; i < stream.length; i++) {
    stream[i] = 0xFF;
  }

  // 5. 根据像素值处理字节流
  for (int y = 0; y < height; ++y) {
    for (int x = 0; x < width; ++x) {
      final pixel = binaryBitmap.getPixel(x, y);
      final total = (pixel.r + pixel.g + pixel.b) ~/ 3;

      // 像素为黑色时，将对应位设为0
      if (total == 0) {
        final byteIndex = y * widthBytes + x ~/ 8;
        final bitIndex = x % 8;
        final mask = 0x80 >> bitIndex;
        stream[byteIndex] &= ~mask; // 将对应位设为0（黑色）
      }
    }
  }

  // 6. 组合完整的TSC命令
  final commandBytes = Uint8List.fromList(utf8.encode(command));
  final fullCommand = Uint8List(commandBytes.length + stream.length + 2);

  fullCommand.setRange(0, commandBytes.length, commandBytes);
  fullCommand.setRange(
    commandBytes.length,
    commandBytes.length + stream.length,
    stream,
  );
  fullCommand[commandBytes.length + stream.length] = 13; // \r
  fullCommand[commandBytes.length + stream.length + 1] = 10; // \n

  return fullCommand;
}

//创建一个文本列表，将传入的文本根据字体大小和限宽进行拆分换行
//[text] 文本内容
//[fontSize] 字体大小
//[maxWidthPx] 最大宽度
List<String> contextFormat(String text, double fontSize, double maxWidthPx) {
  final List<String> lines = <String>[];
  String currentLine = '';
  final TextPainter textPainter = TextPainter(
    textDirection: ui.TextDirection.ltr,
  );

  for (var char in text.characters) {
    textPainter.text = TextSpan(
      text: currentLine + char,
      style: TextStyle(fontSize: fontSize),
    );

    textPainter.layout();
    if (textPainter.width <= maxWidthPx) {
      currentLine += char;
    } else {
      lines.add(currentLine);
      currentLine = char;
    }
  }

  lines.add(currentLine);
  return lines;
}

//表格格式化
//[title] 表格标题
//[bottom] 表格底部
//[tableData] 表格数据
List<List<String>> tableFormat(
  String title,
  String bottom,
  Map<String, List<List<String>>> tableData,
) {
  var list = <List<String>>[];
  if (tableData.isEmpty) return [];
  //取出所有尺码
  var titleList = <String>[];
  var columnsTitleList = <String>[];
  tableData.forEach((k, v) {
    for (var v2 in v) {
      if (!titleList.contains(v2[0])) {
        titleList.add(v2[0]);
      }
    }
  });
  titleList.sort((a, b) => a.toDoubleTry().compareTo(b.toDoubleTry()));
  //指令缺的尺码做补位处理
  tableData.forEach((k, v) {
    var text = <List<String>>[];
    for (var indexText in titleList) {
      text.add(v.firstWhere((e) => e[0] == indexText,
          orElse: () => [indexText, '']));
    }
    v.clear();
    v.addAll(text);
  });
  //添加表格头行
  var printList = <List<String>>[];

  //保存表格列第一格
  columnsTitleList.add(title);
  //保存表格第一行
  printList.add(titleList);

  //添加表格体
  tableData.forEach((k, v) {
    //保存表格列第一格
    columnsTitleList.add(k);
    //保存表格本体所有行
    printList.add([for (var v2 in v) v2[1]]);
  });
  //保存表格列第一格
  columnsTitleList.add(bottom);
  var print = <String>[];
  //保存表格最后一行
  for (var i = 0; i < titleList.length; ++i) {
    var sum = 0.0;
    tableData.forEach((k, v) {
      if (i < titleList.length) {
        sum = sum.add(v[i][1].toDoubleTry());
      }
    });
    print.add(sum.toShowString());
  }
  printList.add(print);
  var max = 6;
  var maxColumns = (titleList.length / max).ceil();
  for (var i = 0; i < maxColumns; ++i) {
    //添加表格
    printList.forEachIndexed((index, data) {
      var s = i * max;
      var t = i * max + max;
      var subData = <String>[];
      //添加行表头
      subData.add(columnsTitleList[index]);
      //添加行
      subData.addAll(data.sublist(
          s, (s < data.length && t <= data.length) ? t : data.length));

      list.add(subData);
    });

    if (i < maxColumns - 1) {
      //加入空行用于区分表格换行
      list.add([]);
    }
  }

  return list;
}

/// 按打印机纸张宽度（毫米）自动换行拆分 [list]，用于位图文字（`_tscBitmapText`）。
///
/// 内部用 [contextFormat]（Flutter [TextPainter] 真实测宽，中/英/印尼文/缅甸文宽度自动算），
/// 把超宽元素拆成多个子串，**超宽部分作为新元素紧随其后**，保持原顺序。
///
/// [paperWidthMm] 纸张可用宽度（毫米）
/// [fontSize]     打印字号，须与同次 `_tscBitmapText` 调用一致
///
/// 例（纸宽 70mm、字号 40）：`substringList(['一段很长的中文标题需换行'], 70, 40)`
List<String> substringList(
    List<String> list, int paperWidthMm, double fontSize) {
  if (paperWidthMm <= 0) return list;
  // 毫米 → 与 contextFormat 一致的测量单位（_dpi 为 dots/mm，见文件顶部）
  final maxWidthPx = paperWidthMm * _dpi.toDouble();
  final result = <String>[];
  for (final item in list) {
    // contextFormat 已按真实字体宽度逐字符测宽并换行，其返回的每一行即一个
    // "不超过限宽的子串"，正好等价于"超宽部分作为新元素插入后面"。
    result.addAll(contextFormat(item, fontSize, maxWidthPx));
  }
  return result;
}

/// 一段连续行使用同一打印宽度的配置（用于 [substringListBySegments]）。
///
/// [lineCount] 该段占多少行；传 `0` 表示“剩余所有行”。
/// [widthMm]  该段每行的纸张可用宽度（毫米）。
class WidthSegment {
  final int lineCount;
  final double widthMm;

  const WidthSegment(this.lineCount, this.widthMm);
}

/// 在 [substringList] 基础上支持**按输出行号分段改变宽度**地自动换行。
///
/// 与 [substringList]（整段同一宽度）不同，本方法逐行选择宽度：前若干行用一种宽度，
/// 接着若干行换一种，其余再用一种，常用于“上窄下宽 / 分区排版”的标签。
///
/// [segments] 宽度段配置，按顺序应用；最后一段 [WidthSegment.lineCount] 传 `0` 表示剩余全部。
/// [fontSize] 打印字号，须与同次 `_tscBitmapText` 调用一致。
///
/// 例：前 4 行 50mm、第 5–7 行 70mm、其余 60mm：
/// ```dart
/// substringListBySegments(list, const [
///   WidthSegment(4, 50),
///   WidthSegment(3, 70),
///   WidthSegment(0, 60),
/// ], 40)
/// ```
/// 处理时逐行确定宽度——若前两个串按 50mm 已拆出 4 行，则第三个串起自动改用 70mm，
/// 保证输出第 1–4 行宽 50mm、第 5–7 行宽 70mm、之后均为 60mm。
List<String> substringListBySegments(
  List<String> list,
  List<WidthSegment> segments,
  double fontSize,
) {
  if (segments.isEmpty) return list;

  double widthMmForLine(int lineNo) {
    var acc = 0;
    for (final seg in segments) {
      if (seg.lineCount <= 0) return seg.widthMm; // 无限段
      if (lineNo <= acc + seg.lineCount) return seg.widthMm;
      acc += seg.lineCount;
    }
    return segments.last.widthMm;
  }

  final tp = TextPainter(textDirection: ui.TextDirection.ltr);
  bool exceeds(String text, double widthMm) {
    tp.text = TextSpan(text: text, style: TextStyle(fontSize: fontSize));
    tp.layout();
    return tp.width > widthMm * _dpi;
  }

  final lines = <String>[];
  var current = '';
  for (final item in list) {
    for (final ch in item.characters) {
      final w = widthMmForLine(lines.length + 1);
      if (current.isNotEmpty && exceeds(current + ch, w)) {
        lines.add(current);
        current = '';
      }
      current += ch;
    }
    if (current.isNotEmpty) {
      lines.add(current);
      current = '';
    }
  }
  return lines;
}

//------------------------------------以上为tsc指令集--------------------------------------

// 财产标签
// 70mm X 40mm
// [id] 资产ID
// [name] 资产名称
// [number] 资产编号
// [date] 日期
Future<List<Uint8List>> labelForProperty(
  String id,
  String name,
  String number,
  String date, {
  bool isCutter = false,
}) async =>
    [
      _tscClearBuffer(),
      _tscSetup(70, 40),
      _tscLine(10, 350, 820, 4),
      _tscQrCode(500, 30,
          'http://jdwx.goldemperor.com/aspx/FACard/CardInfo.aspx?FInterID=$id',
          cell: '6'),
      await _tscBitmapText(100, 360, 90, 'Gold Emperor'),
      if (name.length > 6)
        await _tscBitmapText(50, 60, 40, '名称：${name.substring(0, 6)}'),
      if (name.length > 6)
        await _tscBitmapText(200, 110, 40, name.substring(6, name.length)),
      if (name.length <= 6) await _tscBitmapText(50, 60, 40, '名称：$name'),
      await _tscBitmapText(50, 160, 40, '编号：$number'),
      await _tscBitmapText(50, 260, 40, '日期：$date'),
      _tscEndMode(isCutter),
      _tscPrint()
    ];

//料头标签
//[qrCode] 二维码信息
//[machine] 派工机台
//[shift] 班次
//[startDate] 派工日期
//[factoryType] 工厂型体
//[stubBar] 料头名称
//[stuBarCode] 料头编码
Future<List<Uint8List>> labelForSurplusMaterial({
  required String qrCode,
  required String machine,
  required String shift,
  required String startDate,
  required String factoryType,
  required String stubBar,
  required String stuBarCode,
  double speed = 3.0,
  double density = 10.0,
  bool isCutter = false,
// dart format off
}) async {
  var list = <Uint8List>[];

  list.add(_tscClearBuffer());
  list.add(_tscSetup(75, 45, density: density.toInt(), speed: speed.toInt()));
  list.add(_tscQrCode(
      2 * _dpi, 2 * _dpi + _halfDpi, qrCode.replaceAll('"', '\\["]'),
      cell: '5'));
  list.add(
      await _tscBitmapText(39 * _dpi, 2 * _dpi, 26, '机台:$machine 班次:$shift'));
  list.add(await _tscBitmapText(39 * _dpi, 7 * _dpi, 26, '派工日期:$startDate'));
  list.add(await _tscBitmapText(2 * _dpi, 39 * _dpi, 30, '型体:$factoryType'));
  var format = contextFormat('($stuBarCode)$stubBar', 30, 33.0 * _dpi);
  for (var i = 0; i < format.length; ++i) {
    list.add(
        await _tscBitmapText(39 * _dpi, (13 + 4 * i) * _dpi, 30, format[i]));
  }
  list.add(_tscBox(_dpi, _dpi, 74 * _dpi, 43 * _dpi, crude: 2));
  list.add(_tscLine(39 * _dpi - _halfDpi, _dpi, 2, 38 * _dpi));
  list.add(_tscLine(39 * _dpi - _halfDpi, 6 * _dpi, 36 * _dpi - _halfDpi, 2));
  list.add(_tscLine(39 * _dpi - _halfDpi, 12 * _dpi, 36 * _dpi - _halfDpi, 2));
  list.add(_tscLine(_dpi, 39 * _dpi - _halfDpi, 73 * _dpi, 2));
  list.add(_tscEndMode(isCutter));
  list.add(_tscPrint());

  return list;
}

//通用固定标签
//[qrCode] 二维码内容
//[title]  主标题文本
//[subTitle] 子标题文本
//[content]  主内容文本
//[subContent1]  子内容文本1
//[subContent2]  字内容文本2
//[bottomLeftText1]  左下文本1
//[bottomLeftText2]  左下文本2
//[bottomMiddleText1]  中下文本1
//[bottomMiddleText2]  中下文本2
//[bottomRightText1] 右下文本1
//[bottomRightText2] 右下文本2
Future<List<Uint8List>> labelMultipurposeFixed({
  bool isEnglish = false,
  String qrCode = '',
  String title = '',
  String subTitle = '',
  bool subTitleWrap = true,
  String content = '',
  String specification = '',
  String subContent1 = '',
  String subContent2 = '',
  String bottomLeftText1 = '',
  String bottomLeftText2 = '',
  String bottomMiddleText1 = '',
  String bottomMiddleText2 = '',
  String bottomRightText1 = '',
  String bottomRightText2 = '',
  double speed = 3.0,
  double density = 15.0,
  bool isCutter = false,
}) async {
  var list = <Uint8List>[];
  list.add(_tscClearBuffer());
  list.add(_tscSetup(75, 45, density: density.toInt(), speed: speed.toInt()));
  if (qrCode.isNotEmpty) {
    list.add(_tscQrCode(2 * _dpi, 2 * _dpi + _halfDpi,
        qrCode.contains('"') ? qrCode.replaceAll('"', '\\["]') : qrCode));
    list.add(await _tscBitmapText(19 * _dpi + _halfDpi, 2 * _dpi, 16, qrCode));
  }
  if (title.isNotEmpty) {
    list.add(await _tscBitmapText(
        19 * _dpi + _halfDpi, 4 * _dpi + _halfDpi, 40, title));
  }
  if (subTitleWrap) {
    if (subTitle.isNotEmpty) {
      var format = contextFormat(subTitle, 24, 52.0 * _dpi);
      // 限制子标题行数为2
      var maxLines = format.length > 2 ? 2 : format.length;

      // 创建一个临时列表来存储打印指令
      var printCommands = <Future<Uint8List>>[];

      for (var i = 0; i < maxLines; ++i) {
        // 收集所有打印指令
        printCommands.add(_tscBitmapText(19 * _dpi + _halfDpi,
            (11 + 4 * i) * _dpi - _halfDpi, 24, format[i]));
      }

      // 等待所有指令生成完成并按顺序添加到列表中
      var commands = await Future.wait(printCommands);
      for (var command in commands) {
        list.add(command);
      }
    }
  } else {
    list.add(
        await _tscBitmapText(19 * _dpi + _halfDpi, 12 * _dpi, 40, subTitle));
  }
  if (!isEnglish) {
    if (content.isNotEmpty) {
      var format = contextFormat(content, 28, 69.0 * _dpi);
      for (var i = 0; i < format.length; ++i) {
        //如子内容不为空，则主内容限制行数为2
        if (subContent1.isNotEmpty && subContent2.isNotEmpty && i >= 2) {
          break;
        }
        //如子内容2不为空，则主内容限制行数为3
        if (subContent1.isEmpty && subContent2.isNotEmpty && i >= 3) break;
        //如子内容为空则限制主内容行数为4
        if (i >= 4) break;
        list.add(await _tscBitmapText(
            2 * _dpi, (20 + 4 * i) * _dpi, 28, format[i],
            isBold: false));
      }
    }
  } else {
    list.add(await _tscBitmapText(2 * _dpi, 20 * _dpi, 29, content));
  }
  if (!isEnglish) {
    if (subContent1.isNotEmpty) {
      list.add(await _tscBitmapText(2 * _dpi, 28 * _dpi, 28, subContent1));
    }
  } else {
    if (specification.isNotEmpty) {
      list.add(await _tscBitmapText(2 * _dpi, 24 * _dpi, 28, specification));
    }

    if (subContent1.isNotEmpty) {
      list.add(await _tscBitmapText(2 * _dpi, 28 * _dpi, 28, subContent1));
    }
  }

  if (subContent2.isNotEmpty) {
    list.add(await _tscBitmapText(2 * _dpi, 32 * _dpi, 28, subContent2));
  }

  if (bottomLeftText1.isNotEmpty) {
    if (bottomLeftText2.isNotEmpty) {
      list.add(await _tscBitmapText(2 * _dpi, 37 * _dpi, 23, bottomLeftText1,
          isBold: false));
      list.add(await _tscBitmapText(2 * _dpi, 40 * _dpi, 23, bottomLeftText2,
          isBold: false));
    } else {
      if (bottomLeftText1.length > 6) {
        var format = contextFormat(
          bottomLeftText1,
          23,
          20.0 * _dpi,
        );
        for (var i = 0; i < format.length; ++i) {
          if (i == 0) {
            list.add(await _tscBitmapText(2 * _dpi, 36 * _dpi, 23, format[0],
                isBold: false));
          } else if (i == 1) {
            list.add(await _tscBitmapText(2 * _dpi, 40 * _dpi, 23, format[1],
                isBold: false));
          } else {
            break;
          }
        }
      } else {
        if (bottomLeftText1.length <= 4) {
          list.add(
              await _tscBitmapText(2 * _dpi, 37 * _dpi, 38, bottomLeftText1));
        } else {
          list.add(
              await _tscBitmapText(2 * _dpi, 38 * _dpi, 28, bottomLeftText1));
        }
      }
    }
  }

  if (bottomMiddleText1.isNotEmpty) {
    if (bottomMiddleText2.isNotEmpty) {
      list.add(await _tscBitmapText(
          23 * _dpi + _halfDpi, 36 * _dpi, 22, bottomMiddleText1,
          isBold: false));
      list.add(await _tscBitmapText(
          23 * _dpi + _halfDpi, 40 * _dpi, 22, bottomMiddleText2,
          isBold: false));
    } else {
      list.add(await _tscBitmapText(
          23 * _dpi + _halfDpi, 38 * _dpi, 34, bottomMiddleText1,
          isBold: true));
    }
  }
  if (bottomRightText1.isNotEmpty) {
    if (bottomRightText2.isNotEmpty) {
      list.add(await _tscBitmapText(62 * _dpi, 37 * _dpi, 24, bottomRightText1,
          isBold: false));
      list.add(await _tscBitmapText(62 * _dpi, 40 * _dpi, 24, bottomRightText2,
          isBold: false));
    } else {
      if (bottomRightText1.length > 4) {
        var format = contextFormat(bottomRightText1, 23, 11.0 * _dpi);
        for (var i = 0; i < format.length; ++i) {
          if (i == 0) {
            list.add(await _tscBitmapText(62 * _dpi, 37 * _dpi, 23, format[0],
                isBold: false));
          } else if (i == 1) {
            list.add(await _tscBitmapText(62 * _dpi, 40 * _dpi, 23, format[1],
                isBold: false));
          } else {
            break;
          }
        }
      } else {
        list.add(
            await _tscBitmapText(62 * _dpi, 38 * _dpi, 36, bottomRightText1));
      }
    }
  }
  list.add(_tscBox(_dpi, _dpi, 74 * _dpi, 44 * _dpi, crude: 2));
  list.add(_tscLine(19 * _dpi, _dpi, 2, 19 * _dpi - _halfDpi));
  list.add(_tscLine(23 * _dpi, 36 * _dpi + _halfDpi, 2, 8 * _dpi - _halfDpi));
  list.add(_tscLine(
      61 * _dpi + _halfDpi, 36 * _dpi + _halfDpi, 2, 8 * _dpi - _halfDpi));

  list.add(_tscLine(19 * _dpi, 4 * _dpi + 2, 55 * _dpi, 2));
  list.add(_tscLine(19 * _dpi, 10 * _dpi + 2, 55 * _dpi, 2));
  list.add(_tscLine(_dpi, 20 * _dpi - _halfDpi, 73 * _dpi, 2));
  list.add(_tscLine(_dpi, 36 * _dpi + _halfDpi, 73 * _dpi, 2));

  list.add(_tscEndMode(isCutter));
  list.add(_tscPrint());

  return list;
}

//通用固定标签
//[qrCode] 二维码内容
//[title]  主标题文本
//[subTitle] 子标题文本
//[content]  主内容文本
//[subContent1]  子内容文本1
//[subContent2]  字内容文本2
//[bottomLeftText1]  左下文本1
//[bottomLeftText2]  左下文本2
//[bottomMiddleText1]  中下文本1
//[bottomMiddleText2]  中下文本2
//[bottomRightText1] 右下文本1
//[bottomRightText2] 右下文本2
Future<List<Uint8List>> labelMultipurposeEnglishFixed({
  String qrCode = '',
  String title = '',
  String subTitle = '',
  bool subTitleWrap = true,
  String content = '',
  String specification = '',
  String subContent1 = '',
  String subContent2 = '',
  String bottomLeftText1 = '',
  String bottomLeftText2 = '',
  String bottomMiddleText1 = '',
  String bottomMiddleText2 = '',
  String bottomRightText1 = '',
  String bottomRightText2 = '',
  bool isCutter = false,
}) async {
  var list = <Uint8List>[];

  list.add(_tscClearBuffer());
  list.add(_tscSetup(75, 45));
  if (qrCode.isNotEmpty) {
    list.add(_tscQrCode(2 * _dpi, 2 * _dpi + _halfDpi,
        qrCode.contains('"') ? qrCode.replaceAll('"', '\\["]') : qrCode,
        cell: '5'));
    list.add(await _tscBitmapText(19 * _dpi + _halfDpi, 2 * _dpi, 16, qrCode));
  }
  if (title.isNotEmpty) {
    list.add(await _tscBitmapText(
        19 * _dpi + _halfDpi, 4 * _dpi + _halfDpi, 40, title));
  }
  if (subTitleWrap) {
    if (subTitle.isNotEmpty) {
      var format = contextFormat(subTitle, 30, 54.0 * _dpi);
      for (var i = 0; i < format.length; ++i) {
        //限制子标题行数为2
        if (i >= 2) break;
        list.add(await _tscBitmapText(19 * _dpi + _halfDpi,
            (11 + 4 * i) * _dpi - _halfDpi, 30, format[i]));
      }
    }
  } else {
    list.add(
        await _tscBitmapText(19 * _dpi + _halfDpi, 12 * _dpi, 40, subTitle));
  }
  if (content.isNotEmpty) {
    list.add(await _tscBitmapText(2 * _dpi, 20 * _dpi, 30, content));
  }
  if (specification.isNotEmpty) {
    list.add(await _tscBitmapText(2 * _dpi, 24 * _dpi, 28, specification));
  }
  if (subContent1.isNotEmpty) {
    list.add(await _tscBitmapText(2 * _dpi, 28 * _dpi, 28, subContent1));
  }
  if (subContent2.isNotEmpty) {
    list.add(await _tscBitmapText(2 * _dpi, 32 * _dpi, 28, subContent2));
  }
  if (bottomLeftText1.isNotEmpty) {
    if (bottomLeftText2.isNotEmpty) {
      list.add(await _tscBitmapText(2 * _dpi, 37 * _dpi, 24, bottomLeftText1));
      list.add(await _tscBitmapText(2 * _dpi, 40 * _dpi, 24, bottomLeftText2));
    } else {
      list.add(await _tscBitmapText(2 * _dpi, 38 * _dpi, 36, bottomLeftText1));
    }
  }
  if (bottomMiddleText1.isNotEmpty) {
    if (bottomMiddleText2.isNotEmpty) {
      list.add(await _tscBitmapText(
          23 * _dpi + _halfDpi, 37 * _dpi, 24, bottomMiddleText1));
      list.add(await _tscBitmapText(
          23 * _dpi + _halfDpi, 40 * _dpi, 24, bottomMiddleText2));
    } else {
      list.add(await _tscBitmapText(
          23 * _dpi + _halfDpi, 38 * _dpi, 36, bottomMiddleText1));
    }
  }
  if (bottomRightText1.isNotEmpty) {
    if (bottomRightText2.isNotEmpty) {
      list.add(
          await _tscBitmapText(62 * _dpi, 37 * _dpi, 24, bottomRightText1));
      list.add(
          await _tscBitmapText(62 * _dpi, 40 * _dpi, 24, bottomRightText2));
    } else {
      list.add(
          await _tscBitmapText(62 * _dpi, 38 * _dpi, 36, bottomRightText1));
    }
  }
  list.add(_tscBox(_dpi, _dpi, 74 * _dpi, 44 * _dpi, crude: 2));
  list.add(_tscLine(19 * _dpi, _dpi, 2, 19 * _dpi - _halfDpi));
  list.add(_tscLine(23 * _dpi, 36 * _dpi + _halfDpi, 2, 8 * _dpi - _halfDpi));
  list.add(_tscLine(
      61 * _dpi + _halfDpi, 36 * _dpi + _halfDpi, 2, 8 * _dpi - _halfDpi));

  list.add(_tscLine(19 * _dpi, 4 * _dpi + 2, 55 * _dpi, 2));
  list.add(_tscLine(19 * _dpi, 10 * _dpi + 2, 55 * _dpi, 2));
  list.add(_tscLine(_dpi, 20 * _dpi - _halfDpi, 73 * _dpi, 2));
  list.add(_tscLine(_dpi, 36 * _dpi + _halfDpi, 73 * _dpi, 2));

  list.add(_tscEndMode(isCutter));
  list.add(_tscPrint());

  return list;
}

//通用动态标签
//[qrCode] 二维码内容
//[title]  主标题文本
//[subTitle] 子标题文本
//[tableTitle] 表格标题文本
//[tableTitleTips] 表格标题提示文本
//[tableSubTitle]  表格子标题文本
//[tableFirstLineTitle]  表格第一行标题文本
//[tableLastLineTitle] 表格最后一行标题文本
//[tableData]  表格数据
//[bottomLeftText1]  左下文本1
//[bottomLeftText2]  左下文本2
//[bottomRightText1] 右下文本1
//[bottomRightText2] 右下文本2
Future<List<Uint8List>> labelMultipurposeDynamic({
  bool isCutter = true,
  String qrCode = '',
  String title = '',
  String subTitle = '',
  String tableTitle = '',
  String tableTitleTips = '',
  String tableSubTitle = '',
  List<String> tableSubTitle2 = const [],
  String tableFirstLineTitle = '',
  String tableLastLineTitle = '',
  Map<String, List<List<String>>> tableData = const {},
  String bottomLeftText1 = '',
  String bottomLeftText2 = '',
  String bottomRightText1 = '',
  String bottomRightText2 = '',
  double speed = 3.0,
  double density = 10.0,
}) async {
  var list = <Uint8List>[];

  //标签宽度 纸张75 左右各缩进1 = 75-2
  var width = 73;

  //边距
  var margin = 3;

  //内缩
  var padding = 1;

  //二维码宽度
  var qrCodeWidth = 18;
  var qrCodeShowHeight = 2;

  //主标题文本高度
  var titleTextHeight = 6;
  //表格主标题高度
  var tableTitleHeight = 4;
  var tableTitleWidth = 54;
  var format1 = contextFormat(tableSubTitle, 30, _dpi * 71);
  var format2 = contextFormat(subTitle, 30, 54.0 * _dpi);
  //表格子标题文本高度
  var tableSubTitleHeight = 4 * format1.length;
  var tableSubTitleHeight2 = 4 * ((tableSubTitle2.length / 3).ceil());

  //表格行高
  var tableLineHeight = 5;
  //表格换行 行高
  var tableLineWrap = 2;
  //表格上下边距
  var tableMargin = 4;

  //表格数据
  var table = tableFormat(tableFirstLineTitle, tableLastLineTitle, tableData);
  //表格高度
  var tableHeight = table.where((e) => e.isEmpty).length * tableLineWrap +
      table.where((e) => e.isNotEmpty).length * tableLineHeight +
      tableMargin;
  //底部文本高度
  var bottomTextHeight = 8;

  //height:标签高度 = 边距 + 内缩 + 二维码高度 + 表格主标题高度 + 表格子标题高度 + 动态指令高度 + 底部文本高度 + 内缩 + 边距
  var height = margin +
      padding +
      qrCodeWidth +
      tableTitleHeight +
      tableSubTitleHeight +
      tableHeight +
      bottomTextHeight +
      padding +
      tableSubTitleHeight2 +
      margin;
  var qrCodeX = (1 + padding) * _dpi;
  var qrCodeY = (margin + padding) * _dpi;
  var qrCodeShowX = (1 + padding + qrCodeWidth) * _dpi;
  var qrCodeShowY = margin * _dpi;
  var titleX = (1 + padding + qrCodeWidth) * _dpi;
  var titleY = (margin + qrCodeShowHeight) * _dpi + _halfDpi;
  var subTitleX = (1 + padding + qrCodeWidth) * _dpi;
  var subTitleY =
      (margin + qrCodeShowHeight + titleTextHeight) * _dpi + _halfDpi;
  var tableTitleX = (1 + padding) * _dpi;
  var tableTitleY = (margin + padding + qrCodeWidth) * _dpi;
  var tableTitleTipsX = (1 + tableTitleWidth + padding) * _dpi;
  var tableTitleTipsY = (margin + padding + qrCodeWidth) * _dpi;
  var tableSubTitleX = (1 + padding) * _dpi;
  var tableSubTitleY =
      (margin + padding + qrCodeWidth + tableTitleHeight) * _dpi;
  var bLeftText1X = (1 + padding) * _dpi;
  var bLeftText1Y = (margin +
          padding +
          qrCodeWidth +
          tableTitleHeight +
          tableSubTitleHeight +
          tableHeight +
          tableSubTitleHeight2) *
      _dpi;
  var bLeftText2X = (1 + padding) * _dpi;
  var bLeftText2Y = (margin +
          padding +
          qrCodeWidth +
          tableTitleHeight +
          tableSubTitleHeight +
          tableHeight +
          tableSubTitleHeight2 +
          4) *
      _dpi;
  var bRightText1X = (1 + padding + 35) * _dpi;
  var bRightText1Y = (margin +
          padding +
          qrCodeWidth +
          tableTitleHeight +
          tableSubTitleHeight +
          tableSubTitleHeight2 +
          tableHeight) *
      _dpi;
  var bRightText2X = (1 + padding + 35) * _dpi;
  var bRightText2Y = (margin +
          padding +
          qrCodeWidth +
          tableTitleHeight +
          tableSubTitleHeight +
          tableHeight +
          tableSubTitleHeight2 +
          4) *
      _dpi;

  list.add(_tscEndMode(isCutter));
  list.add(_tscClearBuffer());
  list.add(_tscSetup(width, height,
      sensorDistance: 0, density: density.toInt(), speed: speed.toInt()));

  if (qrCode.isNotEmpty) {
    list.add(_tscQrCode(qrCodeX, qrCodeY,
        qrCode.contains('"') ? qrCode.replaceAll('"', '\\["]') : qrCode));
    list.add(await _tscBitmapText(qrCodeShowX, qrCodeShowY, 16, qrCode));
  }

  if (title.isNotEmpty) {
    list.add(await _tscBitmapText(titleX, titleY, 40, title));
  }

  if (subTitle.isNotEmpty) {
    for (var i = 0; i < format2.length; ++i) {
      //只允许行数为2
      if (i >= 2) break;
      //行高
      var lineHeight = 4;
      list.add(await _tscBitmapText(
          subTitleX, subTitleY + lineHeight * i * _dpi, 27, format2[i]));
    }
  }

  if (tableTitle.isNotEmpty) {
    list.add(await _tscBitmapText(tableTitleX, tableTitleY, 27, tableTitle));
  }

  if (tableTitleTips.isNotEmpty) {
    list.add(await _tscBitmapText(
        tableTitleTipsX, tableTitleTipsY - 2, 30, tableTitleTips));
  }

  if (tableSubTitle.isNotEmpty) {
    for (var i = 0; i < format1.length; ++i) {
      //行高
      var lineHeight = 4;
      list.add(await _tscBitmapText(tableSubTitleX,
          tableSubTitleY + lineHeight * i * _dpi, 30, format1[i]));
    }
  }

  if (tableSubTitle2.isNotEmpty) {
    int result = (tableSubTitle2.length / 3).ceil();

    for (var i = 1; i <= result; ++i) {
      var mes = '';
      tableSubTitle2.forEachIndexed((index, s) {
        if ((index >= (index - 1) * 3) && (index < i * 3)) {
          mes += '$s  ';
        }
      });
      list.add(await _tscBitmapText(
          tableSubTitleX, tableSubTitleY + 4 * i * _dpi, 30, mes));
    }
  }

  if (table.isNotEmpty) {
    var boxY = (margin +
            padding +
            qrCodeWidth +
            tableTitleHeight +
            tableSubTitleHeight +
            1) *
        _dpi;
    for (var line in table) {
      var boxX = (1 + padding) * _dpi;
      var boxH = tableLineHeight * _dpi;
      if (line.isEmpty) {
        boxY += tableLineWrap * _dpi;
        boxH += tableLineWrap * _dpi;
      } else {
        int boxW;
        for (var i = 0; i < line.length; ++i) {
          boxW = i == 0 ? 22 * _dpi : 8 * _dpi;
          if (line[i].isNotEmpty) {
            list.add(
                await _tscBitmapText(boxX + _dpi, boxY + _dpi, 28, line[i]));
          }
          list.add(_tscBox(
              boxX, boxY + _halfDpi, boxW + boxX, boxH + boxY + _halfDpi,
              crude: 2));
          boxX += boxW;
        }
        boxY += tableLineHeight * _dpi;
        boxH += tableLineHeight * _dpi;
      }
    }
  }
  if (bottomLeftText1.isNotEmpty) {
    list.add(
        await _tscBitmapText(bLeftText1X, bLeftText1Y, 27, bottomLeftText1));
  }
  if (bottomLeftText2.isNotEmpty) {
    list.add(
        await _tscBitmapText(bLeftText2X, bLeftText2Y, 27, bottomLeftText2));
  }
  if (bottomRightText1.isNotEmpty) {
    list.add(
        await _tscBitmapText(bRightText1X, bRightText1Y, 27, bottomRightText1));
  }
  if (bottomRightText2.isNotEmpty) {
    list.add(
        await _tscBitmapText(bRightText2X, bRightText2Y, 27, bottomRightText2));
  }
  list.add(_tscLine(
      (padding + qrCodeWidth) * _dpi, margin * _dpi, 2, qrCodeWidth * _dpi));
  list.add(_tscLine(
      (padding + qrCodeWidth) * _dpi,
      (margin + qrCodeShowHeight) * _dpi,
      (width - qrCodeWidth - padding) * _dpi,
      2));
  list.add(_tscLine(
      (padding + qrCodeWidth) * _dpi,
      (margin + qrCodeShowHeight + titleTextHeight) * _dpi,
      (width - qrCodeWidth - padding) * _dpi,
      2));
  list.add(_tscLine(
      _dpi, (margin + qrCodeWidth) * _dpi, (width - padding) * _dpi, 2));
  list.add(_tscBox(_dpi, margin * _dpi, width * _dpi, (height - margin) * _dpi,
      crude: 2));

  //绘制底部裁切线 x坐标=0 y坐标=上边距 +固定区高度 + 动态物料高度 + 动态指令高度 + 页码高度 + 下边距 - 缩进1 width长度=标签宽度
  for (int i = 0; i <= width; i += 2) {
    list.add(_tscLine(i * _dpi, height * _dpi - 2, _dpi, 2));
  }

  list.add(_tscEndMode(isCutter));

  list.add(_tscPrint());

  return list;
}

/// labelMultipurposeDynamic2(
///   qrCode: Uuid().v1(),
///   qrCodeTips: '2446 Pr/pc',
///   title:'PDS26407878-01',
///   subTitleList: '03000017后套里、03000018后套里补强、03000019前套里、03000017后套里、03000018后套里补强、03000019前套里'.split('、'),
///   tableFirstLineTitle: '指令╲尺码',
///   tableLastLineTitle: '合计',
///   tableData:  {
///     '1000065698': [
///       ['35', '55.5'],
///       ['36', '66.6'],
///       ['38', '77.7'],
///       ['39', '77.7'],
///       ['33', '77.7'],
///       ['32', '77.7'],
///     ],
///     'billNo2': [
///       ['35', '55.5'],
///       ['36', '66.6'],
///       ['37', '77.7'],
///       ['38', '77.7'],
///       ['39', '77.7'],
///     ],
///     'billNo3': [
///       ['35', '55.5'],
///       ['36', '66.6'],
///       ['34', '66.6'],
///       ['33', '66.6'],
///       ['37', '77.7'],
///     ],
///   },
///   bottomLeftText: '序号：111/999',
///   bottomRightText: '交期：2026-06-30',
/// ).then((label) {
///   PrintUtil().printLabelList(
///     labelList: [label],
///     start: () {
///       loadingShow('正在下发标签...');
///     },
///     progress: (i, j) {
///       loadingShow('正在下发标签($i/$j)');
///     },
///     finished: (success, fail) {
///       successDialog(
///         title: '标签下发结束',
///         content: '完成${success.length}张, 失败${fail.length}张',
///       );
///     },
///   );
/// });
//通用动态标签
//[qrCode] 二维码内容
//[qrCodeTips] 二维码提示语
//[title] 标题
//[subTitleList] 子标题列表
//[tableFirstLineTitle] 表格第一行标题文本
//[tableLastLineTitle] 表格最后一行标题文本
//[tableData] 表格数据
//[bottomLeftText1] 左下文本1
//[bottomRightText1] 右下文本1
//[speed] 打印速度
//[density] 打印密度
Future<List<Uint8List>> labelMultipurposeDynamic2({
  String qrCode = '',
  String qrCodeTips = '',
  String title = '',
  List<String> subTitleList = const [],
  String tableFirstLineTitle = '',
  String tableLastLineTitle = '',
  Map<String, List<List<String>>> tableData = const {},
  String bottomLeftText1 = '',
  String bottomLeftText2 = '',
  String bottomRightText1 = '',
  String bottomRightText2 = '',
  double speed = 3.0,
  double density = 10.0,
  bool isCutter = true,
}) async {
  var list = <Uint8List>[];

  //标签宽度 纸张75 左右各缩进1 = 75-2
  var width = 73;

  //边距
  var margin = 3;

  //内缩
  var padding = 1;

  //二维码宽度
  var qrCodeWidth = 20;
  var qrCodeShowHeight = 2;

  //二维码底部框高度
  var qrCodeBottomLineHeight = 4;

  //主标题文本高度
  var titleTextHeight = 6;

  if (subTitleList.isNotEmpty) {
    subTitleList = substringListBySegments(
      subTitleList,
      [const WidthSegment(4, 50), const WidthSegment(0, 69)],
      28,
    );
  }
  //表格子标题文本高度
  var titleViewToTableHeight =
      subTitleList.length > 4 ? 4 * (subTitleList.length - 4) : 0;

  //表格行高
  var tableLineHeight = 5;
  //表格换行 行高
  var tableLineWrap = 2;
  //表格上下边距
  var tableMargin = 4;

  //表格数据
  var table = tableFormat(tableFirstLineTitle, tableLastLineTitle, tableData);
  logger.f(table);
  //表格高度
  var tableHeight = table.where((e) => e.isEmpty).length * tableLineWrap +
      table.where((e) => e.isNotEmpty).length * tableLineHeight +
      tableMargin;
  var bottomTextLine1 = bottomLeftText1 + bottomLeftText1;
  var bottomTextLine2 = bottomLeftText2 + bottomLeftText2;
  //底部文本高度
  var bottomTextHeight =
      bottomTextLine1.isNotEmpty && bottomTextLine2.isNotEmpty
          ? 8
          : bottomTextLine1.isEmpty && bottomTextLine2.isEmpty
              ? 0
              : 4;

  //height:标签高度 = 边距 + 内缩 + 二维码宽度 + 二维码底部框高度 + 头部控件到表格的高度 + 表格高度 + 底部文本高度 + 内缩 + 边距
  var height = margin +
      padding +
      qrCodeWidth +
      qrCodeBottomLineHeight +
      titleViewToTableHeight +
      tableHeight +
      bottomTextHeight +
      padding +
      margin;

  var titleX = (1 + padding) * _dpi;
  var titleY = (margin + qrCodeShowHeight) * _dpi + _halfDpi;
  var subTitleX = (1 + padding) * _dpi;
  var subTitleY =
      (margin + qrCodeShowHeight + titleTextHeight) * _dpi + _halfDpi;
  var subTitle2X = (1 + padding) * _dpi;
  var subTitle2Y =
      (margin + qrCodeWidth + qrCodeBottomLineHeight + padding) * _dpi +
          _halfDpi;

  var qrCodeX = (width - qrCodeWidth) * _dpi;
  var qrCodeY = (margin + padding) * _dpi;
  var qrCodeShowX = (1 + padding) * _dpi;
  var qrCodeShowY = margin * _dpi;

  var bLeftText1X = (1 + padding) * _dpi;
  var bLeftText1Y = (margin +
          padding +
          qrCodeWidth +
          qrCodeBottomLineHeight +
          titleViewToTableHeight +
          tableHeight) *
      _dpi;
  var bLeftText2X = (1 + padding) * _dpi;
  var bLeftText2Y = (margin +
          padding +
          qrCodeWidth +
          qrCodeBottomLineHeight +
          titleViewToTableHeight +
          tableHeight +(bottomLeftText1.isNotEmpty?4:0)) *
      _dpi;
  var bRightText1X = (1 + padding + 35) * _dpi;
  var bRightText1Y = (margin +
          padding +
          qrCodeWidth +
          qrCodeBottomLineHeight +
          titleViewToTableHeight +
          tableHeight) *
      _dpi;
  var bRightText2X = (1 + padding + 35) * _dpi;
  var bRightText2Y = (margin +
          padding +
          qrCodeWidth +
          qrCodeBottomLineHeight +
          titleViewToTableHeight +
          tableHeight + (bottomRightText1.isNotEmpty?4:0)) *
      _dpi;

  list.add(_tscEndMode(isCutter));
  list.add(_tscClearBuffer());
  list.add(_tscSetup(
    width,
    height,
    sensorDistance: 0,
    density: density.toInt(),
    speed: speed.toInt(),
  ));

  if (qrCode.isNotEmpty) {
    list.add(_tscQrCode(
      qrCodeX,
      qrCodeY,
      qrCode.contains('"') ? qrCode.replaceAll('"', '\\["]') : qrCode,
    ));
    list.add(await _tscBitmapText(qrCodeShowX, qrCodeShowY, 16, qrCode));
  }

  if (qrCodeTips.isNotEmpty) {
    list.add(await _tscBitmapText(
      (width - qrCodeWidth) * _dpi,
      (qrCodeWidth + margin + padding) * _dpi,
      28,
      qrCodeTips,
    ));
  }

  if (title.isNotEmpty) {
    list.add(await _tscBitmapText(titleX, titleY, 40, title));
  }

  if (subTitleList.isNotEmpty) {
    for (var i = 0; i < subTitleList.length; ++i) {
      //只允许行数为4
      if (i >= 4) break;
      //行高
      var lineHeight = 4;
      list.add(await _tscBitmapText(
        subTitleX,
        subTitleY + lineHeight * i * _dpi,
        28,
        subTitleList[i],
      ));
    }
    //副标题大于4行后在表格上方显示
    if (subTitleList.length > 4) {
      for (var i = 4; i < subTitleList.length; ++i) {
        //行高
        var lineHeight = 4;
        list.add(await _tscBitmapText(
          subTitle2X,
          subTitle2Y + (lineHeight * i - lineHeight * 4) * _dpi,
          28,
          subTitleList[i],
        ));
      }
    }
  }

  if (table.isNotEmpty) {
    var boxY = (margin +
            padding +
            qrCodeWidth +
            qrCodeBottomLineHeight +
            titleViewToTableHeight +
            1) *
        _dpi;
    for (var line in table) {
      var boxX = (1 + padding) * _dpi;
      var boxH = tableLineHeight * _dpi;
      if (line.isEmpty) {
        boxY += tableLineWrap * _dpi;
        boxH += tableLineWrap * _dpi;
      } else {
        int boxW;
        for (var i = 0; i < line.length; ++i) {
          boxW = i == 0 ? 22 * _dpi : 8 * _dpi;
          if (line[i].isNotEmpty) {
            list.add(
              await _tscBitmapText(boxX + _dpi, boxY + _dpi, 28, line[i]),
            );
          }
          list.add(_tscBox(
            boxX,
            boxY + _halfDpi,
            boxW + boxX,
            boxH + boxY + _halfDpi,
            crude: 2,
          ));
          boxX += boxW;
        }
        boxY += tableLineHeight * _dpi;
        boxH += tableLineHeight * _dpi;
      }
    }
  }

  if (bottomLeftText1.isNotEmpty) {
    list.add(
        await _tscBitmapText(bLeftText1X, bLeftText1Y, 30, bottomLeftText1));
  }
  if (bottomLeftText2.isNotEmpty) {
    list.add(
        await _tscBitmapText(bLeftText2X, bLeftText2Y, 30, bottomLeftText2));
  }
  if (bottomRightText1.isNotEmpty) {
    list.add(
        await _tscBitmapText(bRightText1X, bRightText1Y, 30, bottomRightText1));
  }
  if (bottomRightText2.isNotEmpty) {
    list.add(
        await _tscBitmapText(bRightText2X, bRightText2Y, 30, bottomRightText2));
  }

  list.add(_tscLine(
    (width - qrCodeWidth - padding) * _dpi,
    margin * _dpi,
    2,
    (qrCodeWidth + qrCodeBottomLineHeight + padding) * _dpi,
  ));

  list.add(_tscLine(
    padding * _dpi,
    (margin + qrCodeShowHeight) * _dpi,
    (width - qrCodeWidth - padding - padding) * _dpi,
    2,
  ));

  list.add(_tscLine(
    padding * _dpi,
    (margin + qrCodeShowHeight + titleTextHeight) * _dpi,
    (width - qrCodeWidth - padding - padding) * _dpi,
    2,
  ));

  list.add(_tscLine(
    (width - qrCodeWidth - padding) * _dpi,
    (margin + qrCodeWidth) * _dpi,
    qrCodeWidth * _dpi,
    2,
  ));

  list.add(_tscLine(
    _dpi,
    (margin + qrCodeWidth + qrCodeBottomLineHeight + padding) * _dpi,
    (width - padding) * _dpi,
    2,
  ));

  list.add(_tscBox(
    _dpi,
    margin * _dpi,
    width * _dpi,
    (height - margin) * _dpi,
    crude: 2,
  ));

  //绘制底部裁切线 x坐标=0 y坐标=上边距 +固定区高度 + 动态物料高度 + 动态指令高度 + 页码高度 + 下边距 - 缩进1 width长度=标签宽度
  for (int i = 0; i <= width; i += 2) {
    list.add(_tscLine(i * _dpi, height * _dpi - 2, _dpi, 2));
  }
  list.add(_tscEndMode(isCutter));
  list.add(_tscPrint());

  return list;
}

Future<Uint8List> labelImageResize(Uint8List image) async {
  var reImage = img.copyResize(
    img.decodeImage(image)!,
    width: 75 * 8,
    height: 45 * 8,
  );
  return Uint8List.fromList(img.encodePng(reImage));
}

List<Uint8List> testLabel() => [
      _tscClearBuffer(),
      _tscSetup(110, 50, sensorDistance: 0),
      _tscQrCode(10, 10, '1234567890'),
      _tscEndMode(false),
      _tscPrint(),
    ];

Future<Map<String, dynamic>> htmlImageResize(Uint8List bytes) async =>
    await compute(_htmlImageResize, bytes);

Future<Map<String, dynamic>> _htmlImageResize(Uint8List bytes) async {
  img.Image image = img.decodeImage(bytes)!;
  var reImage = img.copyResize(
    img.decodeImage(bytes)!,
    width: (110 * 8).toInt(),
    height: (image.height / (image.width / 110) * 8).toInt(),
    backgroundColor: img.ColorRgb8(0, 0, 0),
  );
  return {
    'width': 110,
    'height': (image.height / (image.width / 110)).toInt(),
    'image': Uint8List.fromList(img.encodePng(reImage)),
  };
}

Future<List<Uint8List>> htmlImageToLabel(Map<String, dynamic> image) async =>
    await compute(_htmlImageToLabel, image);

Future<List<Uint8List>> _htmlImageToLabel(Map<String, dynamic> data) async {
  int speed = data['speed'] ?? 4;
  int density = data['density'] ?? 15;
  bool isDynamic = data['isDynamic'] ?? false;
  Uint8List image = data['image'];
  int width = data['width'];
  int height = data['height'];
  return [
    _tscClearBuffer(),
    _tscSetup(
      width,
      height,
      density: density,
      speed: speed,
      sensorDistance: isDynamic ? 0 : 2,
    ),
    await _tscBitmap(1, 1, image),
    _tscEndMode(isDynamic),
    _tscPrint(),
  ];
}

Future<List<Uint8List>> imageResizeToLabel(Map<String, dynamic> image) async =>
    await compute(_imageResizeToLabel, image);

Future<List<Uint8List>> _imageResizeToLabel(Map<String, dynamic> image) async {
  double pixelRatio = image['pixelRatio'] ?? 1;
  int speed = image['speed'] ?? 4;
  int density = image['density'] ?? 15;
  bool isDynamic = image['isDynamic'] ?? false;
  int width = ((image['width'] as int) / 5.5 / pixelRatio).toInt();
  int height = ((image['height'] as int) / 5.5 / pixelRatio).toInt();
  var reImage = img.copyResize(
    img.decodeImage(image['image'])!,
    width: width * 8,
    height: height * 8,
    backgroundColor: img.ColorRgb8(0, 0, 0),
  );
  var imageUint8List = Uint8List.fromList(img.encodePng(reImage));
  return [
    _tscClearBuffer(),
    _tscSetup(
      width,
      height,
      density: density,
      speed: speed,
      sensorDistance: isDynamic ? 0 : 2,
    ),
    await _tscBitmap(1, 1, imageUint8List),
    _tscEndMode(isDynamic),
    _tscPrint(),
  ];
}

//固定国内大标标签
//[qrCode] 二维码内容
//[title]  主标题文本
//[subTitle] 子标题文本
//[content]  主内容文本
//[bottomLeftText1]  左下文本1
//[bottomMiddleText1]  中下文本1
//[bottomRightText1] 右下文本1
Future<List<Uint8List>> labelMultipurposeBigFixed({
  bool isEnglish = false,
  String qrCode = '',
  String title = '',
  String subTitle = '',
  bool subTitleWrap = true,
  String content = '',
  String bottomLeftText1 = '',
  String bottomMiddleText1 = '',
  String bottomRightText1 = '',
  double speed = 3.0,
  double density = 15.0,
  bool isCutter = false,
}) async {
  var list = <Uint8List>[];
  list.add(_tscClearBuffer());
  list.add(_tscSetup(110, 66,
      density: density.toInt(), speed: speed.toInt(), sensorDistance: 0));
  if (qrCode.isNotEmpty) {
    list.add(_tscQrCode(2 * _dpi, 2 * _dpi + _halfDpi,
        qrCode.contains('"') ? qrCode.replaceAll('"', '\\["]') : qrCode,
        cell: '6'));
    list.add(await _tscBitmapText(28 * _dpi + _halfDpi, 2 * _dpi, 22, qrCode));
  }
  if (title.isNotEmpty) {
    list.add(await _tscBitmapText(
        28 * _dpi + _halfDpi, 6 * _dpi + _halfDpi, 50, title));
  }
  if (subTitleWrap) {
    if (subTitle.isNotEmpty) {
      var format = contextFormat(subTitle, 40, 75.0 * _dpi);
      for (var i = 0; i < format.length; ++i) {
        //限制子标题行数为2
        if (i >= 2) break;
        list.add(await _tscBitmapText(28 * _dpi + _halfDpi,
            (15 + 7 * i) * _dpi - _halfDpi, 40, format[i]));
      }
    }
  } else {
    list.add(
        await _tscBitmapText(28 * _dpi + _halfDpi, 15 * _dpi, 40, subTitle));
  }
  if (!isEnglish) {
    if (content.isNotEmpty) {
      var format = contextFormat(content, 35, 100.0 * _dpi);
      for (var i = 0; i < format.length; ++i) {
        if (i >= 4) break;
        list.add(
            await _tscBitmapText(2 * _dpi, (29 + 6 * i) * _dpi, 35, format[i]));
      }
    }
  } else {
    list.add(await _tscBitmapText(2 * _dpi, 29 * _dpi, 35, content));
  }

  if (bottomLeftText1.isNotEmpty) {
    var format = contextFormat(bottomLeftText1, 30, 30.0 * _dpi);
    if (format.length > 1) {
      for (var i = 0; i < format.length; ++i) {
        if (i >= 3) break;
        list.add(
            await _tscBitmapText(2 * _dpi, (54 + 5 * i) * _dpi, 30, format[i]));
      }
    } else if (format.length == 1) {
      list.add(await _tscBitmapText(2 * _dpi, 56 * _dpi, 30, format[0]));
    }
  }

  if (bottomMiddleText1.isNotEmpty) {
    var format = contextFormat(bottomMiddleText1, 30, 65.0 * _dpi);
    if (format.length > 1) {
      for (var i = 0; i < format.length; ++i) {
        if (i >= 3) break;
        list.add(await _tscBitmapText(
            34 * _dpi, (54 + 5 * i) * _dpi, 30, format[i]));
      }
    } else if (format.length == 1) {
      list.add(await _tscBitmapText(34 * _dpi, 56 * _dpi, 30, format[0]));
    }
  }
  if (bottomRightText1.isNotEmpty) {
    var format = contextFormat(bottomRightText1, 30, 15.0 * _dpi);
    if (format.length > 1) {
      for (var i = 0; i < format.length; ++i) {
        if (i >= 3) break;
        list.add(await _tscBitmapText(
            91 * _dpi, (54 + 5 * i) * _dpi, 30, format[i]));
      }
    } else if (format.length == 1) {
      list.add(await _tscBitmapText(91 * _dpi, 56 * _dpi, 30, format[0]));
    }
  }
  list.add(_tscBox(_dpi, _dpi, 106 * _dpi, 64 * _dpi, crude: 2));
  list.add(_tscLine(27 * _dpi, _dpi, 3, 28 * _dpi - _halfDpi));
  list.add(_tscLine(33 * _dpi, 52 * _dpi + _halfDpi, 3, 12 * _dpi - _halfDpi));
  list.add(_tscLine(
      89 * _dpi + _halfDpi, 52 * _dpi + _halfDpi, 3, 12 * _dpi - _halfDpi));
  //
  list.add(_tscLine(27 * _dpi, 6 * _dpi + 3, 79 * _dpi, 3));
  list.add(_tscLine(27 * _dpi, 14 * _dpi + 3, 79 * _dpi, 3));
  list.add(_tscLine(_dpi, 29 * _dpi - _halfDpi, 105 * _dpi, 3));
  list.add(_tscLine(_dpi, 52 * _dpi + _halfDpi, 105 * _dpi, 3));

  list.add(_tscEndMode(isCutter));
  list.add(_tscPrint());

  return list;
}

//动态国内大标标签
//[qrCode] 二维码内容
//[title]  主标题文本
//[subTitle] 子标题文本
//[content]  主内容文本
//[subContent1]  子内容文本1
//[bottomLeftText1]  左下文本1
//[bottomMiddleText1]  中下文本1
//[bottomRightText1] 右下文本1
Future<List<Uint8List>> labelMultipurposeBigDynamicFixed({
  bool isEnglish = false,
  String qrCode = '',
  String title = '',
  String subTitle = '',
  bool subTitleWrap = true,
  List<String> tableSubTitle2 = const [],
  String content = '',
  String bottomLeftText1 = '',
  String bottomMiddleText1 = '',
  String bottomRightText1 = '',
  double speed = 3.0,
  double density = 15.0,
  bool isCutter = true,
}) async {
  var table = (tableSubTitle2.length) * 6;
  var contentHigh = (4 - contextFormat(content, 35, 100.0 * _dpi).length) * 6;

  var list = <Uint8List>[];
  list.add(_tscClearBuffer());
  list.add(_tscSetup(110, 66 + table - contentHigh,
      density: density.toInt(), speed: speed.toInt(), sensorDistance: 0));
  if (qrCode.isNotEmpty) {
    list.add(_tscQrCode(2 * _dpi, 2 * _dpi + _halfDpi,
        qrCode.contains('"') ? qrCode.replaceAll('"', '\\["]') : qrCode,
        cell: '6'));
    list.add(await _tscBitmapText(28 * _dpi + _halfDpi, 2 * _dpi, 22, qrCode));
  }
  if (title.isNotEmpty) {
    list.add(await _tscBitmapText(
        28 * _dpi + _halfDpi, 6 * _dpi + _halfDpi, 50, title));
  }
  if (subTitleWrap) {
    if (subTitle.isNotEmpty) {
      var format = contextFormat(subTitle, 40, 75.0 * _dpi);
      for (var i = 0; i < format.length; ++i) {
        //限制子标题行数为2
        if (i >= 2) break;
        list.add(await _tscBitmapText(28 * _dpi + _halfDpi,
            (15 + 7 * i) * _dpi - _halfDpi, 40, format[i]));
      }
    }
  } else {
    list.add(
        await _tscBitmapText(28 * _dpi + _halfDpi, 15 * _dpi, 40, subTitle));
  }
  if (!isEnglish) {
    if (content.isNotEmpty) {
      var format = contextFormat(content, 35, 100.0 * _dpi);
      for (var i = 0; i < format.length; ++i) {
        //如子内容为空则限制主内容行数为4
        if (i >= 4) break;
        list.add(
            await _tscBitmapText(2 * _dpi, (29 + 6 * i) * _dpi, 35, format[i]));
      }
    }
  } else {
    list.add(await _tscBitmapText(2 * _dpi, 29 * _dpi, 35, content));
  }

  if (tableSubTitle2.isNotEmpty) {
    for (var i = 0; i < tableSubTitle2.length; ++i) {
      //如子内容为空则限制主内容行数为4
      if (i >= 4) break;
      list.add(await _tscBitmapText(
          2 * _dpi, (59 - contentHigh + 6 * i) * _dpi, 35, tableSubTitle2[i]));
    }
  }

  if (bottomLeftText1.isNotEmpty) {
    var format = contextFormat(bottomLeftText1, 30, 30.0 * _dpi);
    if (format.length > 1) {
      for (var i = 0; i < format.length; ++i) {
        if (i >= 3) break;
        list.add(await _tscBitmapText(2 * _dpi,
            (54 + table - contentHigh + 5 * i) * _dpi, 30, format[i]));
      }
    } else if (format.length == 1) {
      list.add(await _tscBitmapText(
          2 * _dpi, (56 + table - contentHigh) * _dpi, 30, format[0]));
    }
  }

  if (bottomMiddleText1.isNotEmpty) {
    var format = contextFormat(bottomMiddleText1, 30, 65.0 * _dpi);
    if (format.length > 1) {
      for (var i = 0; i < format.length; ++i) {
        if (i >= 3) break;
        list.add(await _tscBitmapText(34 * _dpi,
            (54 + table - contentHigh + 5 * i) * _dpi, 30, format[i]));
      }
    } else if (format.length == 1) {
      list.add(await _tscBitmapText(
          34 * _dpi, (56 + table - contentHigh) * _dpi, 30, format[0]));
    }
  }
  if (bottomRightText1.isNotEmpty) {
    var format = contextFormat(bottomRightText1, 30, 15.0 * _dpi);
    if (format.length > 1) {
      for (var i = 0; i < format.length; ++i) {
        if (i >= 3) break;
        list.add(await _tscBitmapText(91 * _dpi,
            (54 + table - contentHigh + 5 * i) * _dpi, 30, format[i]));
      }
    } else if (format.length == 1) {
      list.add(await _tscBitmapText(
          91 * _dpi, (56 + table - contentHigh) * _dpi, 30, format[0]));
    }
  }
  list.add(_tscBox(_dpi, _dpi, 106 * _dpi, (64 + table - contentHigh) * _dpi,
      crude: 2));
  list.add(_tscLine(27 * _dpi, _dpi, 3, 28 * _dpi - _halfDpi));
  list.add(_tscLine(33 * _dpi, (52 + table - contentHigh) * _dpi + _halfDpi, 3,
      12 * _dpi - _halfDpi)); //第一根竖线
  list.add(_tscLine(
      89 * _dpi + _halfDpi,
      (52 + table - contentHigh) * _dpi + _halfDpi,
      3,
      12 * _dpi - _halfDpi)); //第二根竖线
  list.add(_tscLine(27 * _dpi, 6 * _dpi + 3, 79 * _dpi, 3));
  list.add(_tscLine(27 * _dpi, 14 * _dpi + 3, 79 * _dpi, 3));
  list.add(_tscLine(_dpi, 29 * _dpi - _halfDpi, 105 * _dpi, 3)); //二维码下面的横线
  list.add(_tscLine(_dpi, (52 + table - contentHigh) * _dpi + _halfDpi,
      105 * _dpi, 3)); //底部上面的横线

  list.add(_tscEndMode(isCutter));
  list.add(_tscPrint());

  return list;
}

Future<List<Uint8List>> fixedLabelIndonesia({
      String labelID='',
      String productName='',
      String orderType='',
      String typeBody='',
      String trackNo='',
      String instructionNo='',
      String materialCode='',
      String materialName='',
      Map<String, List> sizeList = const {},
      String inBoxQty='',
      String customsDeclarationUnit='',
      String customsDeclarationType='',
      String pieceNo='',
      String grossWeight='',
      String netWeight='',
      String specifications='',
      String volume='',
      String supplier='',
      String manufactureDate='',
      String consignee='',
      double speed = 3.0,
      double density = 15.0,
      bool isCutter = false,
}) async {
  int labelWidth = 100;
  int labelHeight = 160;
  int padding = 2;
  int qrCodeWidth=22;
  int ulx = padding;//横线x通用坐标
  int sizeListH=sizeList.isEmpty?0:(6+6);
  int sizeListRowWidth=sizeList.isNotEmpty?((labelWidth-padding-padding-18)/sizeList.values.first.length).round():0;

  int ul1y= padding + 10;//横线1y坐标
  int ul2y= padding + 20;//横线2y坐标
  int ul3y= padding + 30;//横线3y坐标
  int ul4y= padding + 40;//横线4y坐标
  int ul5y= padding + 50;//横线5y坐标
  int ul6y= padding + 55;//横线6y坐标
  int ul7y= padding + sizeListH + 55;//横线7y坐标
  int ul8y= padding + sizeListH + 67;//横线8y坐标
  int ul9y= padding + sizeListH + 75;//横线9y坐标
  int ul10y= padding + sizeListH + 85;//横线10y坐标
  int ul11y= padding + sizeListH + 95;//横线11y坐标
  int ul12y= padding + sizeListH + 105;//横线12y坐标
  int ul13y= padding + sizeListH + 125;//横线13y坐标
  int ul14y= padding + sizeListH + 140;//横线14y坐标

  int ulw1 = labelWidth - padding - padding;//横线宽1
  int ulw2 = labelWidth-padding-padding-qrCodeWidth;//横线宽2


  int vl1x= padding + 27;//竖线1x坐标
  int vl2x= padding + 27;//竖线2x坐标
  int vl3x= padding + 50;//竖线3x坐标
  int vl4x= padding + 50;//竖线4x坐标
  int vl5x= padding + 50;//竖线5x坐标
  int vl6x= padding + 74;//竖线6x坐标
  int vl7x= padding + 74;//竖线7x坐标
  int vl8x= padding + 86;//竖线7x坐标


  int vl1y= padding ;//竖线1y坐标
  int vl2y= padding + sizeListH + 55;//竖线2y坐标
  int vl3y= padding + sizeListH + 55;//竖线3y坐标
  int vl4y= padding + sizeListH + 75;//竖线4y坐标
  int vl5y= padding + sizeListH + 105;//竖线5y坐标
  int vl6y= padding ;//竖线6y坐标
  int vl7y= padding + sizeListH + 55;//竖线7y坐标
  int vl8y= padding + sizeListH + 95;//竖线8y坐标

  int vl1w = 55;//竖线1高度
  int vl2w = 85;//竖线2高度
  int vl3w = 12;//竖线3高度
  int vl4w = 20;//竖线4高度
  int vl5w = 20;//竖线5高度
  int vl6w = 10;//竖线6高度
  int vl7w = 85;//竖线7高度
  int vl8w = 10;//竖线8高度

  int stw = padding + 18;//尺码列表第一列宽
  int shl1y = padding + 61;//尺码列表横线1y坐标
  int svlh = 6;//尺码列表竖线高度


  var list = <Uint8List>[];
  // 清空缓冲区
  list.add(_tscClearBuffer());
  //设置纸张
  list.add(_tscSetup(labelWidth, labelHeight, density: density.toInt(), speed: speed.toInt(), sensorDistance: isCutter ? 0 : 2));

  //设置二维码
  if (labelID.isNotEmpty) {
    list.add(_tscQrCode((vl7x + 1) * _dpi, (ul8y + 1) * _dpi, labelID.contains('"') ? labelID.replaceAll('"', '\\["]') : labelID, cell: '4'));
    var labelID1='',labelID2='';
    if(labelID.contains('/')){
      var list=labelID.split('/');
      labelID1='${list.first}/';
      labelID2=list.last;
    }else{
      labelID1=labelID.substring(0,(labelID.length/2).ceil());
      labelID2=labelID.substring((labelID.length/2).ceil());
    }
    list.add(await _tscBitmapText((vl7x + 1) * _dpi, (ul8y + 21) * _dpi, 20, labelID1,isBold: false));
    list.add(await _tscBitmapText((vl7x + 1) * _dpi, (ul8y + 25) * _dpi, 20, labelID2,isBold: false));
  }
  //标签提示文本 从上往下从左往右
  list.add(await _tscBitmapText((padding+1) * _dpi, (padding+1) * _dpi, 26,'品名/Product/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (padding+5) * _dpi, 26,'Produk' ,isBold: false));

  list.add(await _tscBitmapText((padding+1) * _dpi, (ul1y+1) * _dpi, 26,'型体/Style/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (ul1y+5) * _dpi, 26,'Bentuk' ,isBold: false));

  list.add(await _tscBitmapText((padding+1) * _dpi, (ul2y+1) * _dpi, 26,'批次/Lot No/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (ul2y+5) * _dpi, 26,'Banyak No' ,isBold: false));

  list.add(await _tscBitmapText((padding+1) * _dpi, (ul3y+1) * _dpi, 26,'指令号/Order No/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (ul3y+5) * _dpi, 26,'Pesanan No' ,isBold: false));

  list.add(await _tscBitmapText((padding+1) * _dpi, (ul4y+1) * _dpi, 26,'物编/Mtl No/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (ul4y+5) * _dpi, 26,'Nomor material' ,isBold: false));
  list.add(await _tscBitmapText((vl1x+2) * _dpi, (ul4y+4) * _dpi, 26,'物料描述/Mtl Des./Bahan Des' ,isBold: false));

  list.add(await _tscBitmapText((padding+1) * _dpi, (ul7y+2) * _dpi, 30,'数量/Qty/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (ul7y+6) * _dpi, 30,'kuantitas' ,isBold: false));

  list.add(await _tscBitmapText((padding+1) * _dpi, (ul8y+2) * _dpi, 26,'件号/Serial/Seri' ,isBold: false));

  list.add(await _tscBitmapText((padding+1) * _dpi, (ul9y+1) * _dpi, 26,'毛重/G.W/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (ul9y+5) * _dpi, 26,'Berat Kotor' ,isBold: false));
  list.add(await _tscBitmapText((vl3x+2) * _dpi, (ul9y+3) * _dpi, 26,'KGS' ,isBold: false));

  list.add(await _tscBitmapText((padding+1) * _dpi, (ul10y+1) * _dpi, 26,'净重/N.W/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (ul10y+5) * _dpi, 26,'Berat Bersih' ,isBold: false));
  list.add(await _tscBitmapText((vl3x+2) * _dpi, (ul10y+3) * _dpi, 26,'KGS' ,isBold: false));

  list.add(await _tscBitmapText((padding+1) * _dpi, (ul11y+1) * _dpi, 26,'规格/MEA/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (ul11y+5) * _dpi, 26,'Spesifikasi' ,isBold: false));
  list.add(await _tscBitmapText((vl8x+1) * _dpi, (ul11y+3) * _dpi, 26,'cbm' ,isBold: false));

  list.add(await _tscBitmapText((padding+1) * _dpi, (ul12y+7) * _dpi, 26,'供应商/Supplier/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (ul12y+12) * _dpi, 26,'Pemasok' ,isBold: false));
  list.add(await _tscBitmapText((vl5x+1) * _dpi, (ul12y+3) * _dpi, 24,'生产日期/' ,isBold: false));
  list.add(await _tscBitmapText((vl5x+1) * _dpi, (ul12y+8) * _dpi, 24,'Production Date/' ,isBold: false));
  list.add(await _tscBitmapText((vl5x+1) * _dpi, (ul12y+13) * _dpi, 24,'Tanggal produksi' ,isBold: false));

  list.add(await _tscBitmapText((padding+1) * _dpi, (ul13y+1) * _dpi, 26,'收货方/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (ul13y+5) * _dpi, 26,'Consignee/' ,isBold: false));
  list.add(await _tscBitmapText((padding+1) * _dpi, (ul13y+10) * _dpi, 26,'Penerima Barang' ,isBold: false));

  list.add(await _tscBitmapText((vl7x+6) * _dpi, (ul13y+1) * _dpi, 30,'MADE' ,isBold: false));
  list.add(await _tscBitmapText((vl7x+9) * _dpi, (ul13y+5) * _dpi, 30,'IN' ,isBold: false));
  list.add(await _tscBitmapText((vl7x+6) * _dpi, (ul13y+10) * _dpi, 30,'CHINA' ,isBold: false));

  //标签内容文本 从上往下从左往右
  if(productName.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (padding+3) * _dpi, 26, productName,isBold: false));
  if(orderType.isNotEmpty) list.add(await _tscBitmapText((vl6x+1) * _dpi, (padding+3) * _dpi, 26, orderType,isBold: false));

  if(typeBody.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (ul1y+3) * _dpi, 26, typeBody,isBold: false));

  if(trackNo.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (ul2y+3) * _dpi, 26, trackNo,isBold: false));

  if(instructionNo.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (ul3y+3) * _dpi, 26, instructionNo,isBold: false));

  if(materialCode.isNotEmpty) list.add(await _tscBitmapText((padding+1) * _dpi, (ul5y+1) * _dpi, 26, materialCode,isBold: true));
  if(materialName.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (ul5y+1) * _dpi, 26, materialName,isBold: true));

  if(inBoxQty.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (ul7y+4) * _dpi, 26, inBoxQty,isBold: true));
  if(customsDeclarationUnit.isNotEmpty) list.add(await _tscBitmapText((vl3x+1) * _dpi, (ul7y+4) * _dpi, 26, customsDeclarationUnit,isBold: true));
  if(customsDeclarationType.isNotEmpty) list.add(await _tscBitmapText((vl7x+1) * _dpi, (ul7y+4) * _dpi, 26, customsDeclarationType,isBold: true));

  if(pieceNo.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (ul8y+2) * _dpi, 26, pieceNo,isBold: false));

  if(grossWeight.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (ul9y+3) * _dpi, 26, grossWeight,isBold: false));

  if(netWeight.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (ul10y+3) * _dpi, 26, netWeight,isBold: false));

  if(specifications.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (ul11y+3) * _dpi, 26, specifications,isBold: false));
  if(volume.isNotEmpty) list.add(await _tscBitmapText((vl7x+1) * _dpi, (ul11y+3) * _dpi, 26, volume.trimTrailingZeros(),isBold: false));

  if(supplier.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (ul12y+8) * _dpi, 26, supplier,isBold: false));
  if(manufactureDate.isNotEmpty) list.add(await _tscBitmapText((vl7x+1) * _dpi, (ul12y+8) * _dpi, 26, manufactureDate,isBold: false));

  if(consignee.isNotEmpty) list.add(await _tscBitmapText((vl1x+1) * _dpi, (ul13y+5) * _dpi, 26, consignee,isBold: false));

  if(sizeList.isNotEmpty){
    var sizeLine=0;
    for (final entry in sizeList.entries) {
      final k = entry.key;
      final v = entry.value;
      var y = ul6y + sizeLine * 6;
      if (k.isNotEmpty) {
        list.add(await _tscBitmapText((padding + 1) * _dpi, (y + 1) * _dpi, 26, k, isBold: true));
      }
      for (var i = 0; i < v.length; i++) {
        var data = v[i];
        var x = stw + i * sizeListRowWidth;
        if (data.isNotEmpty) {
          list.add(await _tscBitmapText((x + 2) * _dpi, (y + 1) * _dpi, 26, data, isBold: true));
        }
      }
      sizeLine++;
    }

    list.add(_tscLine(ulx * _dpi,  ul6y * _dpi, ulw1* _dpi, 2));
    list.add(_tscLine(padding * _dpi, shl1y * _dpi, ulw1 * _dpi, 2));
    for(var i=0;i<sizeList.values.first.length;i++){
      list.add(_tscLine((stw + i * sizeListRowWidth) * _dpi, ul6y * _dpi, 2, svlh * 2 * _dpi));
    }
  }


  //横线
  list.add(_tscLine(ulx * _dpi,  ul1y * _dpi, ulw1* _dpi, 2));
  list.add(_tscLine(ulx * _dpi,  ul2y * _dpi, ulw1* _dpi, 2));
  list.add(_tscLine(ulx * _dpi,  ul3y * _dpi, ulw1* _dpi, 2));
  list.add(_tscLine(ulx * _dpi,  ul4y * _dpi, ulw1* _dpi, 2));
  list.add(_tscLine(ulx * _dpi,  ul5y * _dpi, ulw1* _dpi, 2));

  list.add(_tscLine(ulx * _dpi,  ul7y * _dpi, ulw1* _dpi, 2));
  list.add(_tscLine(ulx * _dpi,  ul8y * _dpi, ulw1* _dpi, 2));
  list.add(_tscLine(ulx * _dpi,  ul9y * _dpi, ulw2 * _dpi, 2));
  list.add(_tscLine(ulx * _dpi,  ul10y * _dpi, ulw2 * _dpi, 2));
  list.add(_tscLine(ulx * _dpi,  ul11y * _dpi, ulw1* _dpi, 2));
  list.add(_tscLine(ulx * _dpi,  ul12y * _dpi, ulw1* _dpi, 2));
  list.add(_tscLine(ulx * _dpi,  ul13y * _dpi, ulw1* _dpi, 2));
  list.add(_tscLine(ulx * _dpi,  ul14y * _dpi, ulw1* _dpi, 2));


  //竖线 从左往右 从上往下
  list.add(_tscLine(vl1x * _dpi, vl1y *_dpi, 2, vl1w * _dpi));
  list.add(_tscLine(vl2x * _dpi, vl2y * _dpi, 2, vl2w * _dpi));
  list.add(_tscLine(vl3x * _dpi, vl3y * _dpi, 2, vl3w * _dpi));
  list.add(_tscLine(vl4x * _dpi, vl4y * _dpi, 2, vl4w * _dpi));
  list.add(_tscLine(vl5x * _dpi, vl5y * _dpi, 2, vl5w * _dpi));
  list.add(_tscLine(vl6x * _dpi, vl6y * _dpi, 2, vl6w * _dpi));
  list.add(_tscLine(vl7x * _dpi, vl7y * _dpi, 2, vl7w * _dpi));
  list.add(_tscLine(vl8x * _dpi, vl8y * _dpi, 2, vl8w * _dpi));

  //标签外框
  list.add(_tscBox(padding * _dpi, padding * _dpi, (labelWidth-padding) * _dpi, (labelHeight-padding) * _dpi, crude: 2));
  //是否裁切
  list.add(_tscEndMode(isCutter));
  //打印
  list.add(_tscPrint());

  return list;
}


/// 缅甸固定标  OUTSOLE 标签（固定版式，13 行表格 + 双二维码 + 底部 MADE IN CHINA）
/// 标签规格：100mm × 110mm，2mm 边距
Future<List<Uint8List>> dynamicLabelMyanmar({
  String labelID = '', // 标签ID（二维码内容）
  String orderType='',//工厂编号/单据类型
  String myanmarApprovalDocument = '', // 缅甸批文
  String typeBody = '', // 工厂型体
  String trackNo = '', // 跟踪号
  String instructionNo = '', // 指令号
  String materialCode = '', // 物料编号
  Map<String, List> sizeList = const {},//尺码列表
  String size = '', // 尺码
  String inBoxQty = '', // 装箱数
  String customsDeclarationUnit = '', // 报关单位（Quantity 右侧第二格）
  String customsDeclarationType = '', // 报关形式（Quantity 右侧第三格）
  String pieceNo = '', // 件数 / 件号（Package No 行显示）
  String pieceID = '', // 页码（Page:1/35 显示）
  String grossWeight = '', // 毛重
  String netWeight = '', // 净重
  String specifications = '', // 规格
  String volume = '', // 体积
  String supplier = '', // 供应商
  String manufactureDate = '', // 生产日期
  bool hasNotes = false, // 是否打印备注行
  String notes = '', // 备注
  double speed = 3.0,
  double density = 15.0,
  bool isCutter = false,
  int? labelHeight
}) async {
  int padding = 2;//标签边距
  int qrCodeWidth=29;
  int headerHeight = 15;
  int sizeListH=sizeList.isEmpty?10:(5+(sizeList.length*6));
  int labelWidth = 100;
  int sizeListRowWidth=sizeList.isNotEmpty?((labelWidth-padding-padding-18)/sizeList.values.first.length).round():0;

  int ulx = padding;//横线x通用坐标

  int ul1y = padding + 5;//横线1y坐标
  int ul2y = padding + 10;//横线2y坐标
  int ul3y = padding + 15;//横线3y坐标
  int ul4y = padding + sizeListH + 15;//横线4y坐标
  int ul5y = padding + sizeListH + 21;//横线5y坐标
  int ul6y = padding + sizeListH + 30;//横线6y坐标
  int ul7y = padding + sizeListH + 39;//横线7y坐标
  int ul8y = padding + sizeListH + 48;//横线8y坐标
  int ul9y = padding + sizeListH + 57;//横线9y坐标
  int ul10y = padding + sizeListH + 66;//横线10y坐标
  int ul11y = padding + sizeListH + 70;//横线11坐标
  int ul12y = padding + sizeListH + 75;//横线12y坐标

  int ulw1 = labelWidth - padding - padding;//横线宽1
  int ulw2 = labelWidth-padding-padding-qrCodeWidth;//横线宽2

  int vl1x= padding + 24;//竖线1x坐标
  int vl2x= padding + 24;//竖线2x坐标
  int vl3x= padding + 53;//竖线3x坐标
  int vl4x= padding + 53;//竖线4x坐标
  int vl5x= padding + 53;//竖线5x坐标
  int vl6x= padding + 67;//竖线6x坐标
  int vl7x= padding + 79;//竖线7x坐标
  int vl8x= padding + 79;//竖线8x坐标

  int vl1y= padding ;//竖线1y坐标
  int vl2y= padding + headerHeight + sizeListH;//竖线2y坐标
  int vl3y= padding + headerHeight + sizeListH;//竖线3y坐标
  int vl4y= padding + headerHeight + sizeListH + 15;//竖线4y坐标
  int vl5y= padding + headerHeight + sizeListH + 42;//竖线5y坐标
  int vl6y= padding + headerHeight + sizeListH;//竖线6y坐标
  int vl7y= padding + headerHeight + sizeListH + 33;//竖线7y坐标
  int vl8y= padding ;//竖线8y坐标

  int vl1w = 15;//竖线1高度
  int vl2w = 55;//竖线2高度
  int vl3w = 6;//竖线3高度
  int vl4w = 18;//竖线4高度
  int vl5w = 9;//竖线5高度
  int vl6w = 42;//竖线6高度
  int vl7w = 18;//竖线7高度
  int vl8w = 15;//竖线7高度

  int stw = padding + 18;//尺码列表第一列宽
  int shl1y = padding + 20;//尺码列表横线1y坐标
  int svlh = 6;//尺码列表竖线高度
  var list = <Uint8List>[];

  //清空缓冲区
  list.add(_tscClearBuffer());
  //设置纸张
  list.add(_tscSetup(labelWidth, labelHeight ?? ul12y+padding, density: density.toInt(), speed: speed.toInt(), sensorDistance: isCutter ? 0 : 2));

  //设置二维码
  if (labelID.isNotEmpty) {
    list.add(_tscQrCode((vl6x + 1) * _dpi, (ul5y + 1) * _dpi, labelID.contains('"') ? labelID.replaceAll('"', '\\["]') : labelID, cell: '5'));
    list.add(await _tscBitmapText((vl6x + 1) * _dpi, (ul5y + 24) * _dpi, 22, pieceID,isBold: false));
  }

  //标签提示文本 从上往下从左往右
  list.add(await _tscBitmapText((padding + 1) * _dpi, (padding + 1) * _dpi, 26,'Description:' ,isBold: false));


  list.add(await _tscBitmapText((padding + 1) * _dpi, (ul1y + 1) * _dpi, 26,'Style:' ,isBold: false));

  list.add(await _tscBitmapText((padding + 1) * _dpi, (ul2y + 1) * _dpi, 26,'Lot No:' ,isBold: false));

  if(sizeList.isEmpty) {
    list.add(await _tscBitmapText((padding + 1) * _dpi, (ul3y + 1) * _dpi, 26,'Order No:',isBold: false));
    list.add(await _tscBitmapText((padding + 1) * _dpi, (ul3y + 6) * _dpi, 26,'Mtl No:' ,isBold: true));
    list.add(await _tscBitmapText((vl3x + 1) * _dpi, (ul3y + 6) * _dpi, 26,'Size:' ,isBold: true));
  }else{
    list.add(await _tscBitmapText((padding + 1) * _dpi, (ul3y + 1) * _dpi, 26,'Mtl No:' ,isBold: true));
  }

  list.add(await _tscBitmapText((padding + 1) * _dpi, (ul4y + 1) * _dpi, 26,'Quantity:' ,isBold: true));

  list.add(await _tscBitmapText((padding + 1) * _dpi, (ul5y + 3) * _dpi, 26,'Package No:' ,isBold: false));

  list.add(await _tscBitmapText((padding + 1) * _dpi, (ul6y + 3) * _dpi, 26,'Gross Weight:' ,isBold: false));
  list.add(await _tscBitmapText((vl3x + 1) * _dpi, (ul6y + 3) * _dpi, 26, 'KGS' ,isBold: false));

  list.add(await _tscBitmapText((padding + 1) * _dpi, (ul7y + 3) * _dpi, 26,'Net Weight:' ,isBold: false));
  list.add(await _tscBitmapText((vl3x + 1) * _dpi, (ul7y + 3) * _dpi, 26, 'KGS' ,isBold: false));

  list.add(await _tscBitmapText((padding + 1) * _dpi, (ul8y + 3) * _dpi, 26,'MEA.:' ,isBold: false));
  list.add(await _tscBitmapText((vl7x +1 ) * _dpi, (ul8y + 3) * _dpi, 26, 'CBM' ,isBold: false));

  list.add(await _tscBitmapText((padding + 1) * _dpi, (ul9y + 3) * _dpi, 26,'Tracing:' ,isBold: false));
  list.add(await _tscBitmapText((vl3x + 1) * _dpi, (ul9y + 3) * _dpi, 24,'Production Date:' ,isBold: false));

  list.add(await _tscBitmapText((padding + 1) * _dpi, ul10y * _dpi, 26,'Note:' ,isBold: false));

  list.add(await _tscBitmapText((padding+35) * _dpi, (ul11y + 1) * _dpi, 26,'MADE IN CHINA' ,isBold: true));


    //标签内容文本 从上往下从左往右
   if(myanmarApprovalDocument.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, (padding+1) * _dpi, 26, myanmarApprovalDocument,isBold: false));

   if(orderType.isNotEmpty) list.add(await _tscBitmapText((vl8x + 1) * _dpi, (padding + 1) * _dpi, 26,orderType ,isBold: false));

   if(typeBody.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, (ul1y + 1)  * _dpi, 26, typeBody ,isBold: false));

   if(trackNo.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi,(ul2y + 1)  * _dpi, 26, trackNo ,isBold: false));

   if(inBoxQty.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, (ul4y + 1) * _dpi, 26, inBoxQty ,isBold: true));
   if(customsDeclarationUnit.isNotEmpty) list.add(await _tscBitmapText((vl3x + 1) * _dpi, (ul4y + 1) * _dpi, 26, customsDeclarationUnit,isBold: true));
   if(customsDeclarationType.isNotEmpty) list.add(await _tscBitmapText((vl6x + 1) * _dpi, (ul4y + 1) * _dpi, 26, customsDeclarationType ,isBold: true));

   if(pieceNo.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, (ul5y + 3) * _dpi, 26, pieceNo ,isBold: false));

   if(grossWeight.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, (ul6y + 3) * _dpi, 26, grossWeight ,isBold: false));

   if(netWeight.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, (ul7y +3) * _dpi, 26, netWeight ,isBold: false));

   if(specifications.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, (ul8y + 3) * _dpi, 26, specifications,isBold: false));
   if(volume.isNotEmpty) list.add(await _tscBitmapText((vl6x+1) * _dpi, (ul8y + 3) * _dpi, 26, volume.trimTrailingZeros(),isBold: false));

   if(supplier.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, (ul9y + 3) * _dpi, 26, supplier ,isBold: false));
   if(manufactureDate.isNotEmpty) list.add(await _tscBitmapText((vl7x + 1) * _dpi, (ul9y + 3) * _dpi, 24, manufactureDate ,isBold: false));

   if(notes.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, ul10y * _dpi, 26, notes ,isBold: false));

  if(sizeList.isEmpty){
    if(instructionNo.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, (ul3y + 1) * _dpi, 26, instructionNo ,isBold: false));
    if(materialCode.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, (shl1y + 1)  * _dpi, 26, materialCode ,isBold: true));
    if(size.isNotEmpty) list.add(await _tscBitmapText((vl6x + 1) * _dpi, (shl1y + 1) * _dpi, 26, '$size#' ,isBold: true));
    list.add(_tscLine(vl1x * _dpi, shl1y * _dpi, 2, svlh * 2 * _dpi));
    list.add(_tscLine(vl3x * _dpi, shl1y * _dpi, 2, svlh * _dpi));
    list.add(_tscLine(vl6x * _dpi, shl1y * _dpi, 2, svlh * _dpi));
  }else{
    if(materialCode.isNotEmpty) list.add(await _tscBitmapText((vl1x + 1) * _dpi, (ul3y + 1)  * _dpi, 26, materialCode ,isBold: true));

    var sizeLine=0;
    for (final entry in sizeList.entries) {
      final k = entry.key;
      final v = entry.value;
      var y = shl1y + sizeLine * 6;
      if (k.isNotEmpty) {
        list.add(await _tscBitmapText((padding + 1) * _dpi, (y + 1) * _dpi, 26, k, isBold: true));
      }
      for (var i = 0; i < v.length; i++) {
        var data = v[i];
        var x = stw + i * sizeListRowWidth;
        if (data.isNotEmpty) {
          list.add(await _tscBitmapText((x + 2) * _dpi, (y + 1) * _dpi, 26, data, isBold: true));
        }
      }
      list.add(_tscLine(padding * _dpi, (shl1y+ sizeLine * svlh)* _dpi, ulw1 * _dpi, 2));
      sizeLine++;
    }

    list.add(_tscLine(stw * _dpi, shl1y * _dpi, 2,sizeList.length * svlh * _dpi));
    for(var i=0;i<sizeList.values.first.length;i++){
      list.add(_tscLine((stw + i * sizeListRowWidth) * _dpi, shl1y * _dpi, 2, sizeList.length * svlh * _dpi));
    }
  }

   //横线
   list.add(_tscLine(ulx * _dpi, ul1y * _dpi, ulw1 * _dpi, 2));
   list.add(_tscLine(ulx * _dpi, ul2y * _dpi, ulw1 * _dpi, 2));
   list.add(_tscLine(ulx * _dpi, ul3y * _dpi, ulw1 * _dpi, 2));
   list.add(_tscLine(ulx * _dpi, ul4y * _dpi, ulw1 * _dpi, 2));
   list.add(_tscLine(ulx * _dpi, ul5y * _dpi, ulw1 * _dpi, 2));
   list.add(_tscLine(ulx * _dpi, ul6y * _dpi, ulw2 * _dpi, 2));
   list.add(_tscLine(ulx * _dpi, ul7y * _dpi, ulw2 * _dpi, 2));
   list.add(_tscLine(ulx * _dpi, ul8y * _dpi, ulw1 * _dpi, 2));
   list.add(_tscLine(ulx * _dpi, ul9y * _dpi, ulw1 * _dpi, 2));
   list.add(_tscLine(ulx * _dpi, ul10y * _dpi, ulw1 * _dpi, 2));
   list.add(_tscLine(ulx * _dpi, ul11y * _dpi, ulw1 * _dpi, 2));
   list.add(_tscLine(ulx * _dpi, ul12y * _dpi, ulw1 * _dpi, 2));

   //竖线 从左往右 从上往下
   list.add(_tscLine(vl1x * _dpi, vl1y * _dpi, 2, vl1w * _dpi));
   list.add(_tscLine(vl2x * _dpi, vl2y * _dpi, 2, vl2w * _dpi));
   list.add(_tscLine(vl3x * _dpi, vl3y * _dpi, 2, vl3w * _dpi));
   list.add(_tscLine(vl4x * _dpi, vl4y * _dpi, 2, vl4w * _dpi));
   list.add(_tscLine(vl5x * _dpi, vl5y * _dpi, 2, vl5w * _dpi));
   list.add(_tscLine(vl6x * _dpi, vl6y * _dpi, 2, vl6w * _dpi));
   list.add(_tscLine(vl7x * _dpi, vl7y * _dpi, 2, vl7w * _dpi));
   list.add(_tscLine(vl8x * _dpi, vl8y * _dpi, 2, vl8w * _dpi));


   list.add(_tscLine(padding * _dpi, (shl1y) * _dpi, ulw1 * _dpi, 2));
   list.add(_tscLine(vl1x * _dpi, ul3y * _dpi, 2, 5 * _dpi));


   //标签外框
   list.add(_tscBox(padding * _dpi, padding * _dpi, (labelWidth-padding) * _dpi, (labelHeight ?? ul12y) * _dpi, crude: 2));
   //是否裁切
   list.add(_tscEndMode(isCutter));
   //打印
   list.add(_tscPrint());

   return list;
  }
