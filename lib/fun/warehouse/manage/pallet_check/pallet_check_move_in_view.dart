import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_picking_info.dart';
import 'package:jd_flutter/fun/warehouse/manage/pallet_check/pallet_check_logic.dart';
import 'package:jd_flutter/fun/warehouse/manage/pallet_check/pallet_check_state.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/scanner.dart';
import 'package:marquee/marquee.dart';

/// 托盘盘点-移入页：把标签移入指定托盘
///
/// 使用说明：作为独立路由打开；托盘按组展示，支持查看组内标签明细。
class PalletCheckMoveInPage extends StatefulWidget {
  const PalletCheckMoveInPage({super.key});

  @override
  State<PalletCheckMoveInPage> createState() => _PalletCheckMoveInPageState();
}

class _PalletCheckMoveInPageState extends State<PalletCheckMoveInPage> {
  final PalletCheckLogic logic = Get.find<PalletCheckLogic>();
  final PalletCheckState state = Get.find<PalletCheckLogic>().state;

  @override
  void initState() {
    pdaScanner(scan: (code) => logic.moveInScan(code));
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      actions: [
        TextButton(
            onPressed: () => logic.clearNewLabels(),
            child: Text('pallet_check_clear'.tr))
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
                onSubmitted: (v) => logic.moveInScan(v),
                placeholder: 'pallet_check_scan_pallet_hint'.tr,
              ),
            ),
            Expanded(
              child: Obx(() => ListView.builder(
                    itemCount: state.newLabelList.length,
                    itemBuilder: (c, i) => _PalletLabelItem(
                      group: state.newLabelList[i],
                      onTap: () => logic.deleteLabel(i),
                    ),
                  )),
            ),
            SizedBox(
              width: double.infinity,
              child: CombinationButton(
                text: 'pallet_check_confirm_move_in'.tr,
                click: () => logic.moveIn(),
              ),
            )
          ],
        ),
      ),
    );
  }
}

/// 托盘标签分组项
///
/// 使用说明：[group] 为同一托盘下的标签集合。
class _PalletLabelItem extends StatelessWidget {
  _PalletLabelItem({
    required this.group,
    required this.onTap,
  });

  final Function() onTap;
  final List<SapPalletDetailInfo> group;
  final isShow = false.obs;

  @override
  Widget build(BuildContext context) {
    return Obx(() => Container(
          margin: const EdgeInsets.only(bottom: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: Colors.white,
            border: Border.all(width: 2, color: Colors.grey),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => isShow.value = !isShow.value,
                    icon: Icon(
                      isShow.value
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: Colors.grey,
                    ),
                  ),
                  Text(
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
                    onPressed: onTap,
                    icon: const Icon(Icons.delete_forever, color: Colors.red),
                  ),
                ],
              ),
              if (isShow.value)
                for (var sub in group) _PalletLabelSubItem(label: sub)
            ],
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
      margin: const EdgeInsets.only(bottom: 5, left: 10, right: 10),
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
