import 'dart:convert';
import 'dart:core';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:jd_flutter/widget/widgets_to_image_widget.dart';
import 'package:image/image.dart' as img;

import 'custom_widget.dart';
import '../utils/printer/online_print_util.dart';

/// A4 纸打印预览页：把传入的 Widget 逐页截图后用于打印
///
/// 使用说明：
/// - 进入页面后会把 [paperWidgets] 每一项包进 [WidgetsToImage] 截图，并缩放到 A4 尺寸（2380×3368）后转 base64；
/// - 截图完成后 AppBar 右侧出现「网络打印」与「本机打印」两个按钮；截图未完成时显示加载圈；
/// - 页面为单例保护：重复 push 时会自动返回并提示“标签预览页面已经打开”；
/// - 页面需作为独立路由打开（内部使用 `pageBody` + `Get.back()`）。
///
/// 示例：
/// ```dart
/// Get.to(() => PreviewA4Paper(
///   isRotate90: true,
///   paperWidgets: [buildPageOne(), buildPageTwo()],
/// ));
/// ```
class PreviewA4Paper extends StatefulWidget {
  /// 是否把每页内容旋转 90 度后再截图（横向内容打印到纵向纸张时使用）
  final bool isRotate90;

  /// 待打印的页面内容列表，每一项为一页 A4
  final List<Widget> paperWidgets;

  /// 创建 A4 打印预览页
  const PreviewA4Paper({
    super.key,
    this.isRotate90 = false,
    required this.paperWidgets,
  });

  @override
  State<PreviewA4Paper> createState() => _PreviewA4PaperState();
}

class _PreviewA4PaperState extends State<PreviewA4Paper> {
  var widgetList = <Widget>[].obs;
  var a4PaperBase64List = <String>[].obs;
  var a4PaperByteList = <Uint8List>[].obs;
  static bool _isAlreadyOpen = false;

  /// 调用原生打印通道（`channelPrinter` 的 `PrintFile` 方法）打印已截图的 A4 页面
  Future<void> printA4Paper() async {
    if (a4PaperBase64List.isEmpty) return;
    const MethodChannel(channelPrinter)
        .invokeMethod('PrintFile', a4PaperBase64List)
        .then((detectCallback) {
      logger.i(detectCallback);
    }).catchError((e) {
      logger.i(e);
    });
  }

  /// 把截图统一缩放到 A4 打印分辨率（2380×3368）并重新编码为 PNG
  Future<Uint8List> a4PaperImageResize(Uint8List image) async {
    var reImage = img.copyResize(
      img.decodeImage(image)!,
      width: 2380,
      height: 3368,
    );
    return Uint8List.fromList(img.encodePng(reImage));
  }

  @override
  void initState() {
    super.initState();
    if (_isAlreadyOpen) {
      // 如果已经打开，则关闭当前重复的实例
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.back();
        Get.snackbar('common_tip'.tr, 'widget_label_preview_opened'.tr);
      });
      return;
    }
    _isAlreadyOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (var paper in widget.paperWidgets) {
        widgetList.add(WidgetsToImage(
          isRotate90: widget.isRotate90,
          image: (map) async {
            var img = map['image'];
            var rImg = await a4PaperImageResize(img);
            a4PaperBase64List.add(base64Encode(rImg));
            a4PaperByteList.add(img);
          },
          child: paper,
        ));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => pageBody(
          title: 'widget_a4_print_preview'.tr,
          actions: [
            a4PaperBase64List.isNotEmpty
                ? Row(
                    children: [
                      IconButton(
                        onPressed: () => onLinePrintDialog(
                          a4PaperByteList,
                          PrintType.jpg,
                        ),
                        icon: const Icon(Icons.network_check),
                      ),
                      IconButton(
                        onPressed: () => printA4Paper(),
                        icon: const Icon(Icons.print),
                      ),
                    ],
                  )
                : Container(
                    width: 25,
                    height: 25,
                    margin: const EdgeInsets.only(right: 10),
                    child: const CircularProgressIndicator(),
                  ),
          ],
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(5),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  children: [
                    for (var v in widgetList)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 30),
                        child: v,
                      )
                  ],
                ),
              ),
            ),
          ),
        ));
  }

  @override
  void dispose() {
    _isAlreadyOpen = false; // 页面关闭时重置状态
    super.dispose();
  }
}
