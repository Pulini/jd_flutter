import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_picking_scan_info.dart';
import 'package:jd_flutter/fun/warehouse/out/sap_packing_scan/sap_packing_scan_logic.dart';
import 'package:jd_flutter/fun/warehouse/out/sap_packing_scan/sap_packing_scan_state.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';

/// SAP 包装扫描-标签明细页：展示某物料下的标签清单
///
/// 使用说明：作为独立路由打开；标签只读展示，可选中用于包装。
class SapPackingScanLabelPage extends StatefulWidget {
  const SapPackingScanLabelPage({super.key});

  @override
  State<SapPackingScanLabelPage> createState() =>
      _SapPackingScanLabelPageState();
}

/// 标签明细页状态：维护标签列表与选中状态
class _SapPackingScanLabelPageState extends State<SapPackingScanLabelPage> {
  final SapPackingScanLogic logic = Get.find<SapPackingScanLogic>();
  final SapPackingScanState state = Get.find<SapPackingScanLogic>().state;

  Widget _item(PieceMaterialInfo data) =>
      _SapPackingScanLabelItem(data: data);

  @override
  void initState() {
    state.pieceList.value = logic.pieceList('');
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: 'sap_packing_scan_label_detail'.tr,
      actions: [
        Obx(() => CombinationButton(
              isEnabled: state.pieceList.any((v) => v.isSelected.value),
              text: 'sap_packing_scan_delete'.tr,
              click: () => askDialog(
                content: 'sap_packing_scan_confirm_delete_labels'.tr,
                confirm: () => logic.deleteLabels(),
              ),
            )),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Row(
              children: [
                Expanded(
                  child: CupertinoSearchTextField(
                    decoration: BoxDecoration(
                      color: Colors.white54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    placeholder: 'sap_packing_scan_search_placeholder'.tr,
                    onChanged: (v) =>
                        state.pieceList.value = logic.pieceList(v),
                  ),
                ),
                Obx(() => Checkbox(
                      value: state.pieceList.isNotEmpty &&
                          state.pieceList.every((v) => v.isSelected.value),
                      onChanged: (v) {
                        for (var item in state.pieceList) {
                          item.isSelected.value = v!;
                        }
                      },
                    ))
              ],
            ),
          ),
          Expanded(
            child: Obx(() => ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: state.pieceList.length,
                  itemBuilder: (c, i) => _item(state.pieceList[i]),
                )),
          ),
        ],
      ),
    );
  }
}

/// 包装扫描标签项
///
/// 使用说明：[data] 为单条物料标签信息。
class _SapPackingScanLabelItem extends StatelessWidget {
  final PieceMaterialInfo data;

  const _SapPackingScanLabelItem({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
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
                  text: data.pieceId,
                  textColor: Colors.blue.shade900,
                ),
                Obx(() => Checkbox(
                      value: data.isSelected.value,
                      onChanged: (v) => data.isSelected.value = v!,
                    ))
              ],
            ),
          ),
          for (SapPackingScanMaterialInfo item in data.materials) ...{
            const Divider(),
            textSpan(
              hint: 'sap_packing_scan_material_colon'.tr,
              hintColor: Colors.grey.shade700,
              text: '(${item.materialNumber})${item.materialName}',
              isBold: false,
              textColor: Colors.grey,
              maxLines: 2,
            ),
          }
        ],
      ),
    );
  }
}
