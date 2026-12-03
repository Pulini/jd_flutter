import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/carton_label_scan_info.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/scanner.dart';

import 'new_carton_label_scan_logic.dart';
import 'new_carton_label_scan_state.dart';

/// 新箱标签扫描-调整优先级页（新版）
///
/// 使用说明：作为独立路由打开；拖动/输入调整后保存新顺序。
class NewCartonLabelScanPriorityPage extends StatefulWidget {
  const NewCartonLabelScanPriorityPage({super.key});

  @override
  State<NewCartonLabelScanPriorityPage> createState() =>
      _NewCartonLabelScanPriorityPageState();
}

class _NewCartonLabelScanPriorityPageState
    extends State<NewCartonLabelScanPriorityPage> {
  final NewCartonLabelScanLogic logic = Get.find<NewCartonLabelScanLogic>();
  final NewCartonLabelScanState state =
      Get.find<NewCartonLabelScanLogic>().state;

  @override
  void initState() {
    pdaScanner(scan: (barCode) {
      logic.scanController.text = barCode;
      if(barCode.length==20){
        logic.queryPriorityPOCartonLabelInfo(code: barCode);
      }
    });
    super.initState();
  }

  @override
  void dispose() {
    logic.clearPriority();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: 'carton_label_scan_change_priority'.tr,
      body: Obx(() => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                margin: const EdgeInsets.all(5),
                height: 40,
                child: TextField(
                  controller: logic.scanController,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.only(left: 15, right: 10),
                    filled: true,
                    fillColor: Colors.white54,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: const BorderSide(color: Colors.transparent),
                    ),
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                    ),
                    hintText: 'carton_label_scan_input_or_scan'.tr,
                    hintStyle: const TextStyle(color: Colors.grey),
                    prefixIcon: IconButton(
                      onPressed: () => logic.scanController.clear(),
                      icon: const Icon(
                        Icons.replay_circle_filled,
                        color: Colors.red,
                      ),
                    ),
                    suffixIcon: IconButton(
                      onPressed: () => logic.queryPriorityPOCartonLabelInfo(
                          code: logic.scanController.text.toString()),
                      icon: const Icon(
                        Icons.loupe_rounded,
                        color: Colors.green,
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.all(8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.green.shade100,
                      Colors.blue.shade200,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    textSpan(
                      hint: 'carton_label_scan_outside_code'.tr,
                      text: state.priorityCartonLabel.value,
                    ),
                    textSpan(
                      hint: 'carton_label_scan_po_number'.tr,
                      text: state.priorityPo.value,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: state.priorityCartonInsideLabelList.length,
                  itemBuilder: (c, i) => _PriorityInsideLabelItem(
                      data: state.priorityCartonInsideLabelList[i]),
                ),
              ),
              CombinationButton(
                text: 'carton_label_scan_submit'.tr,
                click: () {
                  askDialog(
                      content: 'forming_code_collection_sure_submit'.tr,
                      confirm: () {
                        logic.changePriority();
                      });
                },
              )
            ],
          )),
    );
  }
}

/// 优先级设置的内箱标签项（新版）
///
/// 使用说明：[data] 为箱内标签数据。
class _PriorityInsideLabelItem extends StatelessWidget {
  final LinkDataSizeNewList data;

  const _PriorityInsideLabelItem({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.blue.shade50, Colors.white],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              textSpan(
                hint: 'carton_label_scan_size'.tr,
                text: data.size ?? '',
              ),
              textSpan(
                hint: 'carton_label_scan_inside_label'.tr,
                text: data.priceBarCode ?? '',
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              textSpan(
                hint: 'carton_label_scan_label_qty'.tr,
                text: data.labelCount.toString(),
                textColor: Colors.black,
              ),
              textSpan(
                hint: 'carton_label_scan_scanned_qty'.tr,
                text: data.scanned.toString(),
                textColor: Colors.black,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
