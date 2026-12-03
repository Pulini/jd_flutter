import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_carton_label_binding_info.dart';

import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/scanner.dart';
import 'package:rotated_corner_decoration/rotated_corner_decoration.dart';

import 'sap_inner_box_label_split_logic.dart';
import 'sap_inner_box_label_split_state.dart';

/// SAP 内箱标签拆分页：把一张内箱标签拆成多张
///
/// 使用说明：作为独立路由打开；输入拆分数量后生成新标签并可直接打印。
class SapInnerBoxLabelSplitPage extends StatefulWidget {
  const SapInnerBoxLabelSplitPage({super.key});

  @override
  State<SapInnerBoxLabelSplitPage> createState() =>
      _SapInnerBoxLabelSplitPageState();
}

class _SapInnerBoxLabelSplitPageState extends State<SapInnerBoxLabelSplitPage> {
  final SapInnerBoxLabelSplitLogic logic =
      Get.put(SapInnerBoxLabelSplitLogic());
  final SapInnerBoxLabelSplitState state =
      Get.find<SapInnerBoxLabelSplitLogic>().state;
  var controller = TextEditingController();
  var fn = FocusNode();

  @override
  void initState() {
    pdaScanner(scan: (code) {
      hidKeyboard();
      logic.scanCode(code: code, refresh: () => setState(() {}));
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      actions: [
        Obx(() => logic.canSubmit()
            ? CombinationButton(
                text: 'inner_box_label_split_submit_split'.tr,
                click: () => askDialog(
                  content: 'inner_box_label_split_submit_split_tips'.tr,
                  confirm: () => logic.submitPreSplit(),
                ),
              )
            : Container()),
        Obx(() => state.newLabelList.isNotEmpty &&
                state.newLabelList.any((v) => v.isSelected.value)
            ? CombinationButton(
                text: 'inner_box_label_split_print'.tr,
                click: () {
                  if (logic.isMyanmarLabel()) {
                    askDialog(
                      title: 'inner_box_label_split_print_label'.tr,
                      content: 'inner_box_label_split_print_notes'.tr,
                      confirmText: 'inner_box_label_split_yes'.tr,
                      confirmColor: Colors.blue,
                      confirm: () => logic.printLabel(hasNotes: true),
                      cancelText: 'inner_box_label_split_no'.tr,
                      cancelColor: Colors.blue,
                      cancel: () => logic.printLabel(hasNotes: false),
                    );
                  } else {
                    logic.printLabel();
                  }
                })
            : Container())
      ],
      popTitle: 'inner_box_label_split_exit_split_tips'.tr,
      body: Obx(() => ListView(
            children: [
              if (state.originalLabel != null)
                _SplitNewLabelItem(
                  state: state,
                  logic: logic,
                ),
              for (var sLabel in state.splitLabelList)
                _SplitLabelSubItem(
                  newLabel: sLabel,
                  onDelete: (l) => logic.deletePreSplit(l),
                ),
              for (var nLabel in state.newLabelList)
                _SplitOriginalItem(label: nLabel),
            ],
          )),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    fn.dispose();
    Get.delete<SapInnerBoxLabelSplitLogic>();
    super.dispose();
  }
}

/// 原始标签项（待拆分）
///
/// 使用说明：[label] 为原标签信息。
class _SplitOriginalItem extends StatelessWidget {
  final SapPrintLabelInfo label;
  const _SplitOriginalItem({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 10, right: 10, bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.green.shade100, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    textSpan(
                        hint: 'inner_box_label_split_consignee'.tr,
                        text: label.shipToParty ?? '',
                        textColor: Colors.green.shade800),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        textSpan(
                          hint: 'inner_box_label_split_piece_id'.tr,
                          text: label.pieceID ?? '',
                        ),
                        textSpan(
                          hint: 'inner_box_label_split_supplier'.tr,
                          text: label.supplierNumber ?? '',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Obx(() => Checkbox(
                    value: label.isSelected.value,
                    onChanged: (v) => label.isSelected.value = v!,
                  ))
            ],
          ),
          const Divider(),
          for (SapPrintLabelSubInfo sub in label.subLabel!) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    '(${sub.materialNumber})${sub.materialName}',
                    maxLines: 2,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                textSpan(
                  hint: 'inner_box_label_split_qty'.tr,
                  text: '${sub.inBoxQty.toShowString()}${sub.unit}',
                )
              ],
            ),
            const Divider(),
          ],
        ],
      ),
    );
  }
}

/// 拆分后的新标签项（可修改数量）
///
/// 使用说明：[newLabel] 为拆分生成的标签数据。
class _SplitLabelSubItem extends StatefulWidget {
  final SapLabelSplitInfo newLabel;
  final void Function(SapLabelSplitInfo) onDelete;

  const _SplitLabelSubItem({required this.newLabel, required this.onDelete});

  @override
  State<_SplitLabelSubItem> createState() => _SplitLabelSubItemState();
}

/// 拆分新标签项状态：维护数量输入的编辑态
class _SplitLabelSubItemState extends State<_SplitLabelSubItem> {

  @override
  Widget build(BuildContext context) {
    var textBold = const TextStyle(fontWeight: FontWeight.bold);
    return Container(
      margin: const EdgeInsets.only(left: 10, right: 10, bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange.shade200, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'inner_box_label_split_wait_submit_qty'.tr,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => widget.onDelete(widget.newLabel),
                icon: const Icon(Icons.delete_forever, color: Colors.red),
              )
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text('inner_box_label_split_long'.tr, style: textBold),
              Text('inner_box_label_split_width'.tr, style: textBold),
              Text('inner_box_label_split_height'.tr, style: textBold),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: NumberDecimalEditText(
                  initQty: widget.newLabel.long.value,
                  onChanged: (v) => widget.newLabel.long.value = v,
                ),
              ),
              Expanded(
                child: NumberDecimalEditText(
                  initQty: widget.newLabel.width.value,
                  onChanged: (v) => widget.newLabel.width.value = v,
                ),
              ),
              Expanded(
                child: NumberDecimalEditText(
                  initQty: widget.newLabel.height.value,
                  onChanged: (v) => widget.newLabel.height.value = v,
                ),
              )
            ],
          ),
          for (SapLabelSplitMaterialInfo sub in widget.newLabel.materials) ...[
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '(${sub.materialNumber})${sub.materialName}',
                    maxLines: 2,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                textSpan(
                  hint: 'inner_box_label_split_qty'.tr,
                  text: '${sub.qty.toShowString()}${sub.unit}',
                )
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 新标签汇总项
///
/// 使用说明：[state] 用于读取拆分结果与打印操作。
class _SplitNewLabelItem extends StatelessWidget {
  final SapInnerBoxLabelSplitState state;
  final SapInnerBoxLabelSplitLogic logic;

  const _SplitNewLabelItem({required this.state, required this.logic});

  @override
  Widget build(BuildContext context) {
    var textBold = const TextStyle(fontWeight: FontWeight.bold);
    var oData = state.originalLabel!;
    return Container(
      margin: const EdgeInsets.only(left: 10, right: 10, bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue.shade200, width: 2),
      ),
      foregroundDecoration: oData.isTradeFactory
          ? RotatedCornerDecoration.withColor(
              color: Colors.green,
              badgeCornerRadius: const Radius.circular(8),
              badgeSize: const Size(45, 45),
              textSpan: TextSpan(
                text: 'inner_box_label_split_trade_tag'.tr,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textSpan(
              hint: 'inner_box_label_split_consignee'.tr,
              text: oData.shipToParty ?? '',
              textColor: Colors.green.shade800),
          Row(
            children: [
              expandedTextSpan(
                hint: 'inner_box_label_split_piece_id'.tr,
                text: oData.pieceID ?? '',
              ),
              expandedTextSpan(
                hint: 'inner_box_label_split_supplier'.tr,
                text: oData.supplierNumber ?? '',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text('inner_box_label_split_long'.tr, style: textBold),
              Text('inner_box_label_split_width'.tr, style: textBold),
              Text('inner_box_label_split_height'.tr, style: textBold),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: NumberDecimalEditText(
                  initQty: oData.splitLong.value,
                  onChanged: (v) => oData.splitLong.value = v,
                ),
              ),
              Expanded(
                child: NumberDecimalEditText(
                  initQty: oData.splitWidth.value,
                  onChanged: (v) => oData.splitWidth.value = v,
                ),
              ),
              Expanded(
                child: NumberDecimalEditText(
                  initQty: oData.splitHeight.value,
                  onChanged: (v) => oData.splitHeight.value = v,
                ),
              )
            ],
          ),
          const Divider(),
          for (SapPrintLabelSubInfo sub in oData.subLabel!) ...[
            Padding(
              padding: const EdgeInsets.only(left: 5, bottom: 5),
              child: Text(
                '(${sub.materialNumber})${sub.materialName}',
                maxLines: 2,
                style: textBold,
              ),
            ),
            Row(
              children: [
                const SizedBox(width: 5),
                expandedTextSpan(
                  flex: 2,
                  hint: 'sap_wms_split_label_split_qty'.tr,
                  text: '${sub.canSplitQty.value.toShowString()}${sub.unit}',
                  hintColor:
                      sub.canSplitQty.value == 0 ? Colors.grey : Colors.black,
                  textColor:
                      sub.canSplitQty.value == 0 ? Colors.grey : Colors.blue,
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 3,
                  child: sub.canSplitQty.value == 0
                      ? Text('inner_box_label_split_has_been_split'
                          .trArgs([sub.inBoxQty.toShowString()]))
                      : Row(
                          children: [
                            Text(
                              'inner_box_label_split_split'.tr,
                              style: textBold,
                            ),
                            Expanded(
                              child: NumberDecimalEditText(
                                max: sub.canSplitQty.value,
                                onChanged: (v) => sub.splitQty.value = v,
                              ),
                            )
                          ],
                        ),
                )
              ],
            ),
            const Divider(),
          ],
          SizedBox(
            width: double.infinity,
            child: Obx(() => CombinationButton(
                  isEnabled: oData.hasSplitQty(),
                  text: 'inner_box_label_split_pre_split'.tr,
                  click: () => logic.preSplit(),
                )),
          )
        ],
      ),
    );
  }
}
