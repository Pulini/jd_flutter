import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/printer/online_print_util.dart';
import 'package:jd_flutter/utils/printer/print_util.dart';
import 'package:jd_flutter/utils/printer/tsc_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/widgets_to_image_widget.dart';

import 'custom_widget.dart';
import 'dialogs.dart';

/// 多张标签批量预览页（逐张截图后批量本机打印或网络打印）
///
/// 使用说明：
/// - 作为独立路由打开：`Get.to(() => PreviewLabelList(labelWidgets: [...]))`；
/// - 进入后逐个对 [labelWidgets] 截图，截图期间标题栏显示 `已截图数/总数` 与加载圈；
/// - 全部截图完成后出现「网络打印」「本机打印」按钮，本机打印结果会弹框提示成功/失败张数；
/// - 打印速度、浓度会写入本地缓存，与 `PreviewLabel` 共用同一份配置；
/// - 页面为单例保护：重复 push 会自动返回并提示“标签预览页面已经打开”。
///
/// 示例：
/// ```dart
/// Get.to(() => PreviewLabelList(
///   labelWidgets: orders.map((o) => buildLabel(o)).toList(),
/// ));
/// ```
class PreviewLabelList extends StatefulWidget {
  /// 创建多张标签预览页
  const PreviewLabelList(
      {super.key, required this.labelWidgets, this.isDynamic = false});

  /// 需要预览/打印的标签控件列表，每一项为一张标签
  final List<Widget> labelWidgets;

  /// 是否为动态标签模板（影响下发打印时的指令生成方式），默认 false
  final bool isDynamic;

  @override
  State<PreviewLabelList> createState() => _PreviewLabelListState();
}

class _PreviewLabelListState extends State<PreviewLabelList> {
  var pu = PrintUtil();
  var widgetList = <Widget>[].obs;
  var imageList = <Map<String, dynamic>>[].obs;
  var imageByteList = <Uint8List>[].obs;
  RxDouble printSpeed = 0.0.obs;
  RxDouble printDensity = 0.0.obs;

  static bool _isAlreadyOpen = false;

  /// 逐张生成标签指令后调用本机（蓝牙）打印机批量打印，完成后弹框汇总结果
  Future<void> printLabel() async {
    if (imageList.isEmpty) return;
    loadingShow('widget_generating_label'.tr);
    var labelList = <List<Uint8List>>[];
    for (var label in imageList) {
      labelList.add(await imageResizeToLabel({
        ...label,
        'isDynamic': widget.isDynamic,
        'speed': printSpeed.value.toInt(),
        'density': printDensity.value.toInt(),
      }));
    }
    loadingDismiss();
    pu.printLabelList(
      labelList: labelList,
      finished: (success, fail) {
        successDialog(
          title: 'widget_label_send_finished'.tr,
          content: 'widget_label_send_result'.trArgs(['${success.length}', '${fail.length}']),
        );
      },
    );
  }

  /// 逐张生成标签指令并合并后弹出网络打印机选择框进行网络打印
  Future<void> printLabelOnline() async {
    var list = <Uint8List>[];
    loadingShow('widget_generating_label'.tr);
    for (var image in imageList) {
      list.add(mergeUint8List(
        await imageResizeToLabel({
          ...image,
          'isDynamic': widget.isDynamic,
          'speed': printSpeed.value.toInt(),
          'density': printDensity.value.toInt(),
        }),
      ));
    }
    loadingDismiss();
    onLinePrintDialog(list, PrintType.label);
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
    printSpeed.value = spGet(spSavePrintSpeed) ?? 4;
    printDensity.value = spGet(spSavePrintDensity) ?? 15;
    for (var v in widget.labelWidgets) {
      widgetList.add(WidgetsToImage(
        image: (map) {
          imageList.add(map);
          imageByteList.add(map['image']);
        },
        child: v,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => pageBody(
          title: '标签预览',
          actions: [
            imageList.isNotEmpty
                ? Row(
                    children: [
                      IconButton(
                        onPressed: () => onLinePrintDialog(
                          imageByteList,
                          PrintType.label,
                        ),
                        icon: const Icon(Icons.network_check),
                      ),
                      IconButton(
                        onPressed: () => printLabel(),
                        onLongPress: ()=>pu.showBluetoothDialog(),
                        icon: const Icon(Icons.print),
                      ),
                    ],
                  )
                : Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 25,
                          height: 25,
                          margin: const EdgeInsets.only(right: 10),
                          child: const CircularProgressIndicator(),
                        ),
                        Text('${imageList.length}/${widgetList.length}')
                      ],
                    ),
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
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(10),
                  child: Center(
                    child: Column(
                      children: [
                        for (var v in widgetList)
                          SingleChildScrollView(
                            padding: const EdgeInsets.only(bottom: 10),
                            scrollDirection: Axis.horizontal,
                            child: v,
                          )
                      ],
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
