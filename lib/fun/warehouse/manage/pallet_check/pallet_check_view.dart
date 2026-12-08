import 'package:collection/collection.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_picking_info.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/scanner.dart';

import 'pallet_check_logic.dart';
import 'pallet_check_state.dart';

/// 托盘盘点页：查询并核对托盘标签
///
/// 使用说明：作为独立路由打开；可进入移入页（`PalletCheckMoveInPage`）补充标签。
class PalletCheckPage extends StatefulWidget {
  const PalletCheckPage({super.key});

  @override
  State<PalletCheckPage> createState() => _PalletCheckPageState();
}

class _PalletCheckPageState extends State<PalletCheckPage> {
  final PalletCheckLogic logic = Get.put(PalletCheckLogic());
  final PalletCheckState state = Get.find<PalletCheckLogic>().state;
  var controller = TextEditingController();

  void moveOutDialog() {
    state.isShowMoveOut = true;
    Get.dialog(
      PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text('pallet_check_move_out'.tr),
          content: SizedBox(
            width: 200,
            child: EditText(
              hint: 'pallet_check_input_pallet_hint'.tr,
              controller: controller,
              onChanged: (s) => logic.moveOutScan(code: s),
            ),
          ),
          actions: [
            Obx(() => state.palletAvailable.value
                ? TextButton(
                    onPressed: () {
                      state.isShowMoveOut = false;
                      Get.back();
                      logic.moveOut(
                        controller.text,
                        () => controller.text = '',
                      );
                    },
                    child: Text('dialog_default_confirm'.tr),
                  )
                : Container()),
            TextButton(
              onPressed: () {
                state.isShowMoveOut = false;
                controller.text = '';
                Get.back();
              },
              child: Text(
                'dialog_default_cancel'.tr,
                style: const TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void initScan() {
    pdaScanner(scan: (code) {
      if (state.isShowMoveOut) {
        logic.moveOutScan(code: code, callback: (c) => controller.text = c);
      } else {
        logic.scan(code);
      }
    });
  }

  @override
  void initState() {
    initScan();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      actions: [
        TextButton(
          onPressed: () => logic.clearLabels(),
          child: Text('pallet_check_clear'.tr),
        )
      ],
      body: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: CupertinoSearchTextField(
                decoration: BoxDecoration(
                  color: Colors.white54,
                  borderRadius: BorderRadius.circular(20),
                ),
                onSubmitted: (v) => logic.scan(v),
                placeholder: 'pallet_check_scan_pallet_hint'.tr,
              ),
            ),
            Expanded(
              child: Obx(() => ListView.builder(
                    itemCount: state.labelList.length,
                    itemBuilder: (c, i) => _PalletLabelItem(
                      group: state.labelList[i],
                    ),
                  )),
            ),
            Padding(
              padding: const EdgeInsets.all(5),
              child: Row(
                children: [
                  Obx(() => textSpan(
                      hint: 'pallet_check_progress'.tr,
                      text:
                          '${state.labelList.where((v) => v.every((v2) => v2.isSelect.value)).length} / ${state.labelList.length}')),
                  const Spacer(),
                  Obx(() => textSpan(
                      hint: 'pallet_check_pallet'.tr,
                      text: state.palletNo.value)),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Obx(() => CombinationButton(
                        combination: Combination.left,
                        isEnabled: state.labelList.isNotEmpty &&
                            state.labelList
                                .any((v) => v.any((v2) => v2.isSelect.value)),
                        backgroundColor: Colors.orange,
                        text: 'pallet_check_move_out'.tr,
                        click: () => moveOutDialog(),
                      )),
                ),
                Expanded(
                  child: Obx(() => CombinationButton(
                        isEnabled: state.palletNo.value.isNotEmpty,
                        combination: Combination.middle,
                        backgroundColor: Colors.green,
                        text: 'pallet_check_move_in'.tr,
                        click: () => logic.moveInBack(() => initScan()),
                      )),
                ),
                Expanded(
                  child: Obx(() => CombinationButton(
                        isEnabled: state.labelList.isNotEmpty,
                        combination: Combination.right,
                        text: 'pallet_check_print_list'.tr,
                        click: () => logic.print(),
                      )),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    Get.delete<PalletCheckLogic>();
    super.dispose();
  }
}

/// 托盘标签分组项
///
/// 使用说明：[group] 为同一托盘下的标签集合。
class _PalletLabelItem extends StatelessWidget {
  _PalletLabelItem({required this.group});

  final List<SapPalletDetailInfo> group;

  final isShow = false.obs;

  @override
  Widget build(BuildContext context) {
    var partList = groupBy(group, (v) => v.labelNumber).values.toList();
    return Obx(() => InkWell(
          onLongPress: () {
            if (group.every((v) => v.isSelect.value)) {
              for (var v in group) {
                v.isSelect.value = false;
              }
            } else {
              for (var v in group) {
                v.isSelect.value = true;
              }
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 5),
            padding: const EdgeInsets.only(left: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: group.every((v) => v.isSelect.value)
                  ? Colors.green.shade50
                  : Colors.white,
              border: Border.all(
                color: group.every((v) => v.isSelect.value)
                    ? Colors.green
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    group.every((v) => v.isSelect.value)
                        ? const Icon(
                            Icons.check_circle_outline,
                            color: Colors.green,
                          )
                        : const Icon(Icons.circle_outlined, color: Colors.grey),
                    const SizedBox(width: 5),
                    Text(
                      palletTitle(group),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: group.every((v) => v.isSelect.value)
                            ? Colors.green
                            : Colors.grey,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => isShow.value = !isShow.value,
                      icon: Icon(
                        isShow.value
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
                if (isShow.value)
                  for (var sub in partList) _PalletLabelSubItem(part: sub)
              ],
            ),
          ),
        ));
  }
}

/// 托盘内的单个标签项
///
/// 使用说明：[part] 为 SAP 托盘明细标签数据。
class _PalletLabelSubItem extends StatelessWidget {
  const _PalletLabelSubItem({required this.part});

  final List<SapPalletDetailInfo> part;

  @override
  Widget build(BuildContext context) {
    return Obx(() => Container(
          padding: const EdgeInsets.all(5),
          margin: const EdgeInsets.only(bottom: 5, right: 10),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  part.every((v) => v.isSelect.value)
                      ? const Icon(Icons.check_circle_outline,
                          color: Colors.green)
                      : const Icon(Icons.circle_outlined, color: Colors.grey),
                  const SizedBox(width: 5),
                  Text(
                    part.first.pieceNo ?? '',
                    style: TextStyle(
                      color: part.every((v) => v.isSelect.value)
                          ? Colors.green
                          : Colors.blueAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    part.first.customsDeclarationType ?? '',
                    style: TextStyle(color: Colors.red.shade400),
                  )
                ],
              ),
              for (var material
                  in groupBy(part, (v) => v.sizeMaterialCode ?? '').values)
                Row(
                  children: [
                    Text(
                      material.first.sizeMaterialCode ?? '',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const Spacer(),
                    Text(
                      textAlign: TextAlign.end,
                      '${material.map((v) => v.quantity ?? 0.0).reduce((a, b) => a.add(b))} ${material.first.unit}',
                      style: const TextStyle(color: Colors.black54),
                    )
                  ],
                ),
            ],
          ),
        ));
  }
}
