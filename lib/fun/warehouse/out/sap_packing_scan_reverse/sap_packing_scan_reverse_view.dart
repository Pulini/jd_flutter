import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_picking_scan_info.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/scanner.dart';

import 'sap_packing_scan_reverse_logic.dart';
import 'sap_packing_scan_reverse_state.dart';

/// SAP 包装扫描-反装箱页：撤销已包装的标签
///
/// 使用说明：作为独立路由打开；撤销后标签回到待包装状态。
class SapPackingScanReversePage extends StatefulWidget {
  const SapPackingScanReversePage({super.key});

  @override
  State<SapPackingScanReversePage> createState() =>
      _SapPackingScanReversePageState();
}

/// 反装箱页状态：维护已包装标签列表
class _SapPackingScanReversePageState extends State<SapPackingScanReversePage> {
  final SapPackingScanReverseLogic logic =
      Get.put(SapPackingScanReverseLogic());
  final SapPackingScanReverseState state =
      Get.find<SapPackingScanReverseLogic>().state;

  Widget _item(SapPackingScanReverseLabelInfo data) =>
      _SapPackingScanReverseItem(data: data, logic: logic);

  @override
  void initState() {
    pdaScanner(scan: (code) => logic.reverseScan(code));
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      actions: [
        Obx(() => textSpan(
            hint: 'sap_packing_scan_piece_count_colon'.tr,
            text: state.reverseLabelList.isEmpty
                ? '0'
                : state.reverseLabelList
                    .map((v) => v.pieceNo ?? 0)
                    .reduce((a, b) => a.add(b))
                    .toShowString())),
        const SizedBox(width: 10)
      ],
      body: Column(
        children: [
          Expanded(
            child: Obx(() => ListView.builder(
                  padding: const EdgeInsets.only(left: 7, right: 7),
                  itemCount: state.reverseLabelList.length,
                  itemBuilder: (c, i) => _item(state.reverseLabelList[i]),
                )),
          ),
          SizedBox(
            width: double.infinity,
            child: Obx(() => CombinationButton(
                  isEnabled: state.reverseLabelList.isNotEmpty,
                  text: 'sap_packing_scan_reverse'.tr,
                  click: () => logic.reverseLabel(),
                )),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    Get.delete<SapPackingScanReverseLogic>();
    super.dispose();
  }
}

/// 反装箱标签项
///
/// 使用说明：[data] 为标签信息，[logic] 用于撤销操作。
class _SapPackingScanReverseItem extends StatelessWidget {
  final SapPackingScanReverseLabelInfo data;
  final SapPackingScanReverseLogic logic;

  const _SapPackingScanReverseItem({
    required this.data,
    required this.logic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(7),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 40,
            child: Row(
              children: [
                expandedTextSpan(
                  hint: 'sap_packing_scan_piece_id_colon'.tr,
                  text: data.pieceId ?? '',
                  textColor: Colors.blue.shade900,
                ),
                IconButton(
                  onPressed: () => askDialog(
                    content: 'sap_packing_scan_confirm_delete_label'.tr,
                    confirm: () => logic.deleteReverseLabel(data),
                  ),
                  icon: const Icon(Icons.delete_forever, color: Colors.red),
                )
              ],
            ),
          ),
          for (SapPackingScanReverseLabelMaterialInfo item
              in data.materialList!) ...{
            const Divider(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                expandedTextSpan(
                  hint: 'sap_packing_scan_material_colon'.tr,
                  text: '(${item.materialNumber})${item.materialName}'
                      .allowWordTruncation(),
                  maxLines: 3,
                ),
                const SizedBox(width: 10),
                textSpan(
                  hint: 'sap_packing_scan_qty_colon'.tr,
                  text: '${item.commonQty.toShowString()} ${item.commonUnit}',
                )
              ],
            )
          }
        ],
      ),
    );
  }
}
