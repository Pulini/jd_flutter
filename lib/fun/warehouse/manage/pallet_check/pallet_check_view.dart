import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_picking_info.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/scanner.dart';
import 'package:marquee/marquee.dart';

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
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                state.isShowMoveOut = false;
                Get.back();
                logic.moveOut(controller.text, () => controller.text = '');
              },
              child: Text('dialog_default_confirm'.tr),
            ),
            TextButton(
              onPressed: () {
                state.isShowMoveOut = false;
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
        logic.moveOutScan(code: code, callback: () => controller.text = code);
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
                            state.labelList.any((v) => v.any((v2) => v2.isSelect.value)),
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
    return Obx(() => InkWell(
          onLongPress: () {
            for (var v in group) {
              v.isSelect.value = !v.isSelect.value;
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
                    Text(
                      group.first.outBoxLabelNumber?.isEmpty==true?'散件货 ${group.where((v)=>v.isSelect.value).length} / ${group.length}':
                      group.length == 1
                          ? group.first.pieceNo ?? ''
                          : group.first.outBoxLabelPieceNo ?? '',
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
                  for (var sub in group) _PalletLabelSubItem(label: sub)
              ],
            ),
          ),
        ));
  }
}

/// 托盘内的单个标签项
///
/// 使用说明：[label] 为 SAP 托盘明细标签数据。
class _PalletLabelSubItem extends StatelessWidget {
  const _PalletLabelSubItem({required this.label});

  final SapPalletDetailInfo label;

  @override
  Widget build(BuildContext context) {
    var titleStyle = TextStyle(
      fontWeight: FontWeight.bold,
      color: label.isSelect.value ? Colors.green : Colors.grey.shade600,
    );
    return Container(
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
              Text(
                '(${label.materialCode})',
                style: titleStyle,
              ),
              Expanded(
                child: SizedBox(
                  height: 20,
                  child: Marquee(
                    text: label.materialName ?? '',
                    style: titleStyle,
                    scrollAxis: Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    pauseAfterRound: const Duration(seconds: 3),
                    startPadding: 10,
                    blankSpace: 10,
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  label.customsDeclarationType ?? '',
                  style: TextStyle(color: Colors.red.shade400),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  label.pieceNo ?? '',
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  textAlign: TextAlign.end,
                  '${label.quantity} ${label.unit}',
                  style: const TextStyle(color: Colors.black54),
                ),
              )
            ],
          ),
        ],
      ),
    );
  }
}
