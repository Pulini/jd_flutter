import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/stuff_quality_inspection_info.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';

void selectInstruction({
  required double unqualifiedQty,
  required double shortQty,
  required List<Map<String, String>> params,
  required Function(List<InstructionInfo>) next,
  required Function() cancel,
}) {
  getInstructionList(
    params: params,
    success: (list) {
      debugPrint('list=${list.length}');
      var title = Row(
        children: [
          Expanded(
            child: Container(
              height: 35,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                color: Colors.green.shade100,
              ),
              child: Center(
                child: Obx(() => Checkbox(
                    value: list.isNotEmpty &&
                        list.every((v) => v.isSelected.value),
                    onChanged: (c) {
                      for (var v in list) {
                        v.isSelected.value = c!;
                      }
                    })),
              ),
            ),
          ),
          ExpandedFrameText(
            backgroundColor: Colors.green.shade100,
            flex: 3,
            text: 'stuff_quality_inspection_instruction_no'.tr,
          ),
          ExpandedFrameText(
            flex: 2,
            backgroundColor: Colors.green.shade100,
            text: 'stuff_quality_inspection_quantity'.tr,
          )
        ],
      );

      var total = Row(
        children: [
          ExpandedFrameText(
            backgroundColor: Colors.blue.shade100,
            text: 'stuff_quality_inspection_total'.tr,
          ),
          ExpandedFrameText(
            backgroundColor: Colors.blue.shade100,
            flex: 3,
            text: '',
          ),
          Obx(() => ExpandedFrameText(
                flex: 2,
                backgroundColor: Colors.blue.shade100,
                text: list
                    .where((v) => v.isSelected.value)
                    .map((v) => v.qty ?? 0.0)
                    .fold<double>(0.0, (a, b) => a.add(b))
                    .toShowString(),
              ))
        ],
      );

      Get.dialog(
        PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(
              'stuff_quality_inspection_confirm_return_by_instruction'.tr,
            ),
            content: SizedBox(
              width: 300,
              height: 400,
              child: Column(
                children: [
                  Row(
                    children: [
                      expandedTextSpan(
                          hint: 'stuff_quality_inspection_unqualified_label'.tr,
                          text: unqualifiedQty.toShowString()),
                      expandedTextSpan(
                          hint: 'stuff_quality_inspection_short_code_label'.tr,
                          text: shortQty.toShowString()),
                      expandedTextSpan(
                          hint: 'stuff_quality_inspection_total_label'.tr,
                          text: unqualifiedQty.add(shortQty).toShowString()),
                    ],
                  ),
                  title,
                  Expanded(
                    child: ListView.builder(
                      itemCount: list.length + 1,
                      itemBuilder: (c, i) => i == list.length
                          ? total
                          : Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 35,
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      color: Colors.transparent,
                                    ),
                                    child: Center(
                                      child: Obx(() => Checkbox(
                                          value: list[i].isSelected.value,
                                          onChanged: (c) {
                                            list[i].isSelected.value = c!;
                                          })),
                                    ),
                                  ),
                                ),
                                ExpandedFrameText(
                                  flex: 3,
                                  text: list[i].instruction ?? '',
                                ),
                                ExpandedFrameText(
                                  flex: 2,
                                  text: list[i].qty.toShowString(),
                                )
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  if (list.every((v) => !v.isSelected.value)) {
                    errorDialog(
                        content:
                            'stuff_quality_inspection_please_select_instruction'
                                .tr);
                    return;
                  }
                  var qty = list
                      .where((v) => v.isSelected.value)
                      .map((v) => v.qty ?? 0.0)
                      .reduce((a, b) => a.add(b));
                  if(qty<unqualifiedQty.add(shortQty)){
                    errorDialog(
                        content:
                            'stuff_quality_inspection_instruction_qty_insufficient'
                                .tr);
                    return;
                  }
                  Get.back();
                  next.call(list.where((v) => v.isSelected.value).toList());
                },
                child: Text('stuff_quality_inspection_yes'.tr),
              ),
              TextButton(
                onPressed: () {
                  Get.back();
                  cancel.call();
                },
                child: Text(
                  'stuff_quality_inspection_no'.tr,
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      );
    },
    error: (msg) => errorDialog(content: msg),
  );
}

void getInstructionList({
  required List<Map<String, String>> params,
  required Function(List<InstructionInfo>) success,
  required Function(String msg) error,
}) {
  sapPost(
    loading: 'stuff_quality_inspection_getting_instruction_list'.tr,
    method: webApiSapGetInstruction,
    body: {
      'GT_REQITEMS': params,
    },
  ).then((response) {
    if (response.resultCode == resultSuccess) {
      success.call(
          [for (var item in response.data) InstructionInfo.fromJson(item)]);
    } else {
      error.call(response.message ?? 'query_default_error'.tr);
    }
  });
}
