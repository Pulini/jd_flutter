import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/utils/printer/online_print_util.dart';

import 'package:jd_flutter/utils/printer/print_util.dart';
import 'package:jd_flutter/utils/printer/tsc_util.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/widgets_to_image_widget.dart';

import 'custom_widget.dart';

/// 单张标签预览页（可调打印速度/浓度，支持本机打印与网络打印）
///
/// 使用说明：
/// - 作为独立路由打开：`Get.to(() => PreviewLabel(labelWidget: xxx))`；
/// - 进入后由 [WidgetsToImage] 把 [labelWidget] 截图，截图完成前标题栏显示加载圈；
/// - 打印速度（1~10）、浓度（1~15）滑块值会写入本地缓存（`spSavePrintSpeed` / `spSavePrintDensity`），下次进入沿用；
/// - 打印图标长按可打开蓝牙打印机选择框；
/// - 页面为单例保护：重复 push 会自动 `Get.back()` 并提示“标签预览页面已经打开”。
///
/// 示例：
/// ```dart
/// Get.to(() => PreviewLabel(
///   labelWidget: buildLabel(order),
///   isDynamic: true,
/// ));
/// ```
class PreviewLabel extends StatefulWidget {
  /// 创建单张标签预览页
  const PreviewLabel({
    super.key,
    required this.labelWidget,
    this.isDynamic = false,
  });

  /// 需要预览/打印的标签控件
  final Widget labelWidget;

  /// 是否为动态标签模板（影响下发打印时的指令生成方式），默认 false
  final bool isDynamic;

  @override
  State<PreviewLabel> createState() => _PreviewLabelState();
}

class _PreviewLabelState extends State<PreviewLabel> {
  var pu = PrintUtil();
  var image = <String, dynamic>{}.obs;
  var imageByteList = <Uint8List>[].obs;
  RxDouble printSpeed = 0.0.obs;
  RxDouble printDensity = 0.0.obs;
  static bool _isAlreadyOpen = false;

  /// 组装当前速度/浓度参数并把截图转成标签指令，调用本机（蓝牙）打印
  Future<void> printLabel() async {
    if (image.isEmpty) return;
    loadingShow('widget_generating_label'.tr);
    var label = await imageResizeToLabel({
      ...image,
      'isDynamic': widget.isDynamic,
      'speed': printSpeed.value.toInt(),
      'density': printDensity.value.toInt(),
    });
    loadingDismiss();
    pu.printLabel(
      label: label,
      start: () {
        loadingShow('work_reporting_label_issuing'.tr);
      },
      success: () {
        loadingDismiss();
        successDialog(content: 'widget_label_issue_complete'.tr);
      },
      failed: () {
        loadingDismiss();
        errorDialog(content: 'widget_label_issue_failed'.tr);
      },
    );
  }

  @override
  void initState() {
    if (_isAlreadyOpen) {
      // 如果已经打开，则关闭当前重复的实例
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.back();
        Get.snackbar('common_tip'.tr, 'widget_label_preview_opened'.tr);
      });
      return;
    }
    _isAlreadyOpen = true;
    printSpeed.value = spGet(spSavePrintSpeed) ?? 4;
    printDensity.value = spGet(spSavePrintDensity) ?? 15;
    super.initState();
  }

  /// 生成标签指令后弹出网络打印机选择框进行网络打印
  Future<void> onlinePrint() async {
    onLinePrintDialog([
      mergeUint8List(
        await imageResizeToLabel({
          ...image,
          'isDynamic': widget.isDynamic,
          'speed': printSpeed.value.toInt(),
          'density': printDensity.value.toInt(),
        }),
      )
    ], PrintType.label);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => pageBody(
          title: 'widget_preview_label'.tr,
          actions: [
            image.isNotEmpty
                ? Row(
                    children: [
                      IconButton(
                        onPressed: () => onlinePrint(),
                        icon: const Icon(Icons.network_check),
                      ),
                      IconButton(
                        onPressed: () => printLabel(),
                        onLongPress: ()=>pu.showBluetoothDialog(),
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
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 10, right: 10),
                child: Row(
                  children: [
                    Text('widget_print_speed'.tr),
                    Expanded(
                      child: Obx(() => Slider(
                            value: printSpeed.value,
                            min: 1,
                            max: 10,
                            divisions: 9,
                            thumbColor: Colors.blueAccent,
                            activeColor: Colors.green.shade300,
                            onChanged: (v) {
                              printSpeed.value = v;
                              spSave(spSavePrintSpeed, v);
                            },
                          )),
                    ),
                    Obx(() => Text(printSpeed.value.toShowString())),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 10, right: 10),
                child: Row(
                  children: [
                    Text('widget_print_density'.tr),
                    Expanded(
                      child: Obx(() => Slider(
                            value: printDensity.value,
                            min: 1,
                            max: 15,
                            divisions: 14,
                            thumbColor: Colors.blueAccent,
                            activeColor: Colors.green.shade300,
                            onChanged: (v) {
                              printDensity.value = v;
                              spSave(spSavePrintDensity, v);
                            },
                          )),
                    ),
                    Obx(() => Text(printDensity.value.toShowString())),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: WidgetsToImage(
                        image: (map) async {
                          image.value = map;
                          imageByteList.add(map['image']);
                        },
                        child: widget.labelWidget,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )),
    );
  }

  @override
  void dispose() {
    _isAlreadyOpen = false; // 页面关闭时重置状态
    super.dispose();
  }
}
