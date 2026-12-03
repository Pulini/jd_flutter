import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_wms_reprint_label_info.dart';
import 'package:jd_flutter/route.dart';

import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';
import 'package:jd_flutter/widget/scanner.dart';

import 'sap_wms_split_label_logic.dart';
import 'sap_wms_split_label_state.dart';

/// SAP WMS 标签拆分页：按数量拆分 WMS 标签
///
/// 使用说明：作为独立路由打开；输入拆分数量后执行拆分，可重新打印原标签。
class SapWmsSplitLabelPage extends StatefulWidget {
  const SapWmsSplitLabelPage({super.key});

  @override
  State<SapWmsSplitLabelPage> createState() => _SapWmsSplitLabelPageState();
}

class _SapWmsSplitLabelPageState extends State<SapWmsSplitLabelPage> {
  final SapWmsSplitLabelLogic logic = Get.put(SapWmsSplitLabelLogic());
  final SapWmsSplitLabelState state = Get.find<SapWmsSplitLabelLogic>().state;

  var factoryWarehouseController = LinkOptionsPickerController(
    PickerType.sapFactoryWarehouse,
    saveKey:
        '${RouteConfig.sapWmsSplitLabel.name}${PickerType.sapFactoryWarehouse}',
  );
  var controller = TextEditingController();
  var fn = FocusNode();

  void split() {
    hidKeyboard();
    logic.split(
      splitQty: controller.text.toDoubleTry(),
      input: () => fn.requestFocus(),
      finish: () => controller.text = '',
    );
  }

  @override
  void initState() {
    pdaScanner(scan: (code) {
      hidKeyboard();
      logic.scanCode(code);
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      actions: [
        TextButton(
          onPressed: () => askDialog(
            content: 'sap_wms_split_label_submit_split_info_tips'.tr,
            confirm: () => logic.submitSplit(),
          ),
          child: Text('sap_wms_split_label_submit'.tr),
        ),
      ],
      body: Column(
        children: [
          LinkOptionsPicker(pickerController: factoryWarehouseController),
          Expanded(
            child: Obx(() => ListView(
                  padding: const EdgeInsets.only(left: 8, right: 8),
                  children: [
                    if (state.hasOriginalLabel.value)
                      _SplitOriginalLabelItem(
                        state: state,
                        controller: controller,
                        fn: fn,
                        onSplit: split,
                      ),
                    for (var item
                        in state.labelList.where((v) => v.isNewLabel == 'X'))
                      _SplitLabelItem(
                        label: item,
                        onTap: () {
                          if (item.isNewLabel == 'X') {
                            setState(() => item.select = !item.select);
                          }
                        },
                      )
                  ],
                )),
          ),
          Row(
            children: [
              Expanded(
                child: CombinationButton(
                  text: 'sap_wms_split_label_delete_label'.tr,
                  click: () => logic.deleteLabel(),
                  combination: Combination.left,
                ),
              ),
              Expanded(
                child: CombinationButton(
                  text: 'sap_wms_split_label_reprint_label'.tr,
                  click: () => logic.reprintLabel(
                    factory: factoryWarehouseController
                        .getPickItem1()
                        .pickerId(),
                    warehouse: factoryWarehouseController
                        .getPickItem2()
                        .pickerId(),
                  ),
                  combination: Combination.right,
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    fn.dispose();
    Get.delete<SapWmsSplitLabelLogic>();
    super.dispose();
  }
}

/// 原始标签拆分项（含数量输入框）
///
/// 使用说明：[state] 为拆分页状态，[controller]/[fn] 控制数量输入与焦点，[onSplit] 为拆分回调。
class _SplitOriginalLabelItem extends StatelessWidget {
  final SapWmsSplitLabelState state;
  final TextEditingController controller;
  final FocusNode fn;
  final VoidCallback onSplit;

  const _SplitOriginalLabelItem({
    required this.state,
    required this.controller,
    required this.fn,
    required this.onSplit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue.shade200, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textSpan(
            hint: 'sap_wms_split_label_material'.tr,
            text:
                '(${state.originalLabel!.materialCode})${state.originalLabel!.materialName}',
            textColor: Colors.green.shade900,
            maxLines: 2,
          ),
          Row(
            children: [
              expandedTextSpan(
                hint: 'sap_wms_split_label_type_body'.tr,
                text: state.originalLabel!.typeBody ?? '',
                maxLines: 2,
              ),
              if (state.originalLabel!.size?.isNotEmpty == true)
                textSpan(
                  hint: 'sap_wms_split_label_size'.tr,
                  text: state.originalLabel!.size ?? '',
                  textColor: Colors.green.shade900,
                ),
            ],
          ),
          const Divider(),
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: Colors.blue, width: 2),
            ),
            child: Row(
              children: [
                const SizedBox(width: 10),
                textSpan(
                  hint: 'sap_wms_split_label_split_qty'.tr,
                  text:
                      '${state.originalLabel!.quantity.toShowString()} ${state.originalLabel!.unit}',
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: TextField(
                    focusNode: fn,
                    onSubmitted: (value) => onSplit(),
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp("[0-9.]"))
                    ],
                    onChanged: (c) {
                      if (c.toDoubleTry() >
                          (state.originalLabel!.quantity ?? 0)) {
                        controller.text = (state.originalLabel!.quantity ?? 0)
                            .toShowString();
                      }
                    },
                    controller: controller,
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.only(
                        top: 0,
                        bottom: 0,
                        left: 15,
                        right: 10,
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade200,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: const BorderSide(
                          color: Colors.transparent,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide:
                            const BorderSide(color: Colors.blue, width: 2),
                      ),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                      ),
                      hintStyle: const TextStyle(color: Colors.white),
                      suffixIcon: CombinationButton(
                        text: 'sap_wms_split_label_split_out'.tr,
                        click: () => onSplit(),
                      ),
                    ),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}

/// 拆分结果标签项
///
/// 使用说明：[label] 为拆分生成的标签，[onTap] 为点击回调。
class _SplitLabelItem extends StatelessWidget {
  final ReprintLabelInfo label;
  final VoidCallback onTap;

  const _SplitLabelItem({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: () {
          if (label.isNewLabel == 'X') {
            onTap();
          }
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: label.select ? Colors.blue.shade100 : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: label.select
                ? Border.all(color: Colors.green, width: 2)
                : Border.all(color: Colors.white, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  expandedTextSpan(
                    hint: 'sap_wms_split_label_material'.tr,
                    text: '(${label.materialCode})${label.materialName}',
                    textColor: Colors.green.shade900,
                    maxLines: 2,
                  ),
                  Checkbox(
                    value: label.select,
                    onChanged: (c) => onTap(),
                  )
                ],
              ),
              textSpan(hint: 'sap_wms_split_label_type_body'.tr, text: label.typeBody ?? ''),
              const Divider(indent: 10, endIndent: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  textSpan(
                    hint: 'sap_wms_split_label_size'.tr,
                    text: label.size ?? '',
                    textColor: Colors.green.shade900,
                  ),
                  textSpan(
                    hint: 'sap_wms_split_label_qty'.tr,
                    text: '${label.quantity.toShowString()} ${label.unit}',
                  ),
                ],
              ),
            ],
          ),
        ));
  }
}
