import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide FormData;
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/utils/dio_manager.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/printer/online_print_util.dart';
import 'package:jd_flutter/utils/printer/tsc_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:webcontent_converter/webcontent_converter.dart';

/// Web 模板标签批量预览页（服务端下发 HTML 标签，逐张转图后网络打印）
///
/// 使用说明：
/// - 作为独立路由打开：`Get.to(() => PreviewWebLabelList(labelCodes: list, hasMaterialList: 1))`；
/// - 进入后自动请求 `public/interfaces/app/getBqModel` 获取 HTML 标签，并用 `WebcontentConverter`
///   把每个 HTML 渲染成图片（宽固定 110mm，高度按比例换算）；
/// - 渲染期间标题栏显示 `已渲染/总数` 与加载圈，全部完成后出现打印按钮；
/// - 打印速度/浓度会本地缓存，调整后会清空已生成的打印指令缓存（`labelByteMap`）以便重新生成；
/// - 接口失败或渲染异常会弹错误框，接口业务失败时还会自动返回上一页。
///
/// 示例：
/// ```dart
/// Get.to(() => PreviewWebLabelList(
///   labelCodes: [{'BQID': '123', 'ZBQLX': '01'}],
///   hasMaterialList: 1, // 1 打印物料明细，0 不打印
/// ));
/// ```
class PreviewWebLabelList extends StatefulWidget {
  /// 创建 Web 模板标签预览页
  const PreviewWebLabelList(
      {super.key, required this.labelCodes, required this.hasMaterialList});

  /// 标签编码列表，每项形如 `{'BQID': 标签ID, 'ZBQLX': 标签类型}`
  final List<Map<String, dynamic>> labelCodes;

  /// 是否打印物料明细：1 打印，0 不打印（提交给服务端的 `ShowMaterials`）
  final int hasMaterialList;

  @override
  State<PreviewWebLabelList> createState() => _PreviewWebLabelListState();
}

class _PreviewWebLabelListState extends State<PreviewWebLabelList> {
  RxDouble printSpeed = 0.0.obs;
  RxDouble printDensity = 0.0.obs;
  var labelList = <String>[].obs;
  var htmlImages = <Uint8List>[].obs;
  var reImageList = <Map<String, dynamic>>[];
  var labelByteMap = <Uint8List>[];
  late MediaQueryData mediaQueryData;

  /// 请求标签 HTML 并逐张渲染为图片（结果写入 `labelList` / `htmlImages` / `reImageList`）
  void runTask() {
    var dio = Dio()..interceptors.add(DioManager.simpleInterceptors);
    loadingShow('widget_getting_label_info'.tr);
    dio.post(
      isTestUrl()
          ? 'http://192.168.99.103:9095/m'
          : 'https://erp.goldemperor.com:9051/m',
      queryParameters: {'xwl': 'public/interfaces/app/getBqModel'},
      data: {
        'bqList': widget.labelCodes,
        'ShowMaterials': widget.hasMaterialList,
      },
    ).then((response) async {
      loadingDismiss();
      var json = jsonDecode(response.data);
      if (json['successed'] == true) {
        labelList.value = [for (var json in json['data']) json];
        for (var web in labelList) {
          var bytes = await WebcontentConverter.contentToImage(content: web);
          var map = await htmlImageResize(bytes);
          reImageList.add({
            'width': 110,
            'height': (map['height'] / (map['width'] / 110)).toInt(),
            'image': map['image'],
          });
          htmlImages.add(bytes);
        }
      } else {
        errorDialog(content: json['message'], back: () => Get.back());
      }
    }, onError: (e) {
      loadingDismiss();
      errorDialog(content: 'widget_preview_error'.trArgs([e.toString()]));
    });
  }

  @override
  void initState() {
    printSpeed.value = spGet(spSavePrintSpeed) ?? 4;
    printDensity.value = spGet(spSavePrintDensity) ?? 15;
    WidgetsBinding.instance.addPostFrameCallback((_) => runTask());
    super.initState();
  }

  /// 按屏幕尺寸计算预览图显示宽度（大屏取一半、手机取 90%，横屏按高度换算）
  double getImageWidth() {
    if (mediaQueryData.size.width >= 600) {
      return mediaQueryData.size.width > mediaQueryData.size.height
          ? mediaQueryData.size.height * 0.5
          : mediaQueryData.size.width * 0.5;
    } else {
      return mediaQueryData.size.width > mediaQueryData.size.height
          ? mediaQueryData.size.height * 0.9
          : mediaQueryData.size.width * 0.9;
    }
  }

  /// 把预览图转成打印指令（已生成则复用缓存）并弹出网络打印机选择框
  Future<void> printLabel() async {
    if (labelByteMap.isEmpty) {
      for (var i = 0; i < reImageList.length; ++i) {
        loadingShow('widget_generating_label_data'
            .trArgs([i.toString(), reImageList.length.toString()]));
        labelByteMap.add(mergeUint8List(
          await htmlImageToLabel({
            ...reImageList[i],
            'isDynamic': true,
            'speed': printSpeed.value.toInt(),
            'density': printDensity.value.toInt(),
          }),
        ));
      }
      loadingDismiss();
    }
    onLinePrintDialog(
      labelByteMap,
      PrintType.label,
    );
  }

  @override
  Widget build(BuildContext context) {
    mediaQueryData = MediaQuery.of(context);
    return Container(
      decoration: backgroundColor(),
      child: Obx(
        () => Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text('widget_web_label_preview'.tr),
            actions: [
              htmlImages.length == labelList.length && labelList.isNotEmpty
                  ? IconButton(
                      onPressed: () => printLabel(),
                      icon: const Icon(Icons.print, color: Colors.blueAccent),
                    )
                  : Row(
                      children: [
                        Text('${'widget_generating_label_progress'.trArgs([
                              '${htmlImages.length}',
                              '${labelList.length}'
                            ])}   '),
                        const CircularProgressIndicator(
                          color: Colors.green,
                        ),
                        const SizedBox(width: 10)
                      ],
                    ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 10, right: 10),
                child: Row(
                  children: [
                    Text('widget_print_speed'.tr),
                    Expanded(
                      child: Slider(
                        value: printSpeed.value,
                        min: 1,
                        max: 10,
                        divisions: 9,
                        thumbColor: Colors.blueAccent,
                        activeColor: Colors.green.shade300,
                        onChanged: (v) {
                          printSpeed.value = v;
                          spSave(spSavePrintSpeed, v);
                          labelByteMap.clear();
                        },
                      ),
                    ),
                    Text(printSpeed.value.toShowString()),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 10, right: 10),
                child: Row(
                  children: [
                    Text('widget_print_density'.tr),
                    Expanded(
                      child: Slider(
                        value: printDensity.value,
                        min: 1,
                        max: 15,
                        divisions: 14,
                        thumbColor: Colors.blueAccent,
                        activeColor: Colors.green.shade300,
                        onChanged: (v) {
                          printDensity.value = v;
                          spSave(spSavePrintDensity, v);
                          labelByteMap.clear();
                        },
                      ),
                    ),
                    Text(printDensity.value.toShowString()),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(10),
                  child: Center(
                    child: Column(
                      children: [
                        for (var v in htmlImages)
                          SingleChildScrollView(
                            padding: const EdgeInsets.only(bottom: 10),
                            scrollDirection: Axis.horizontal,
                            child: Image.memory(
                              v,
                              width: getImageWidth(),
                              fit: BoxFit.contain,
                            ),
                          )
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
