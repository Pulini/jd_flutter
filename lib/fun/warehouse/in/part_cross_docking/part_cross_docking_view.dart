import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/bar_code.dart';
import 'package:jd_flutter/fun/warehouse/in/part_cross_docking/part_cross_docking_dialog.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/scanner.dart';

import 'part_cross_docking_logic.dart';
import 'part_cross_docking_state.dart';

/// 零件越库（直接转运）扫码页：扫描条码完成越库
///
/// 使用说明：作为独立路由打开；扫码结果由 `PartCrossDockingLogic` 校验并记录。
class PartCrossDockingPage extends StatefulWidget {
  const PartCrossDockingPage({super.key});

  @override
  State<PartCrossDockingPage> createState() => _PartCrossDockingPageState();
}

class _PartCrossDockingPageState extends State<PartCrossDockingPage> {
  final PartCrossDockingLogic logic = Get.put(PartCrossDockingLogic());
  final PartCrossDockingState state = Get.find<PartCrossDockingLogic>().state;
  var inputController = TextEditingController();
  var refreshController = EasyRefreshController(controlFinishRefresh: true);

  void manuallyAdd() {
    if (inputController.text.isNotEmpty) {
      logic.scanCode(inputController.text);
    } else {
      msgDialog(content: 'part_cross_docking_scan_hint'.tr);
    }
  }

  Widget _item(BarCodeInfo item) =>
      _PartCrossDockingItem(item: item, logic: logic);

  @override
  void initState() {
    pdaScanner(scan: (code) => logic.scanCode(code));
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      body: Padding(
        padding: const EdgeInsets.only(left: 10, right: 10),
        child: Column(
          children: [
            TextField(
              maxLines: 1,
              minLines: 1,
              onSubmitted: (value) => manuallyAdd(),
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.deny(RegExp(r'[\n\r\s]')),
              ],
              controller: inputController,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.only(
                  top: 0,
                  bottom: 0,
                  left: 15,
                  right: 10,
                ),
                label: Text('part_cross_docking_scan_hint'.tr),
                filled: true,
                fillColor: Colors.grey.shade200,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: const BorderSide(
                    color: Colors.transparent,
                  ),
                ),
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(30)),
                ),
                hintStyle: const TextStyle(color: Colors.white),
                prefixIcon: IconButton(
                  onPressed: () => inputController.clear(),
                  icon: const Icon(
                    Icons.replay_circle_filled,
                    color: Colors.red,
                  ),
                ),
                suffixIcon: IconButton(
                  onPressed: () => manuallyAdd(),
                  icon: const Icon(
                    Icons.add_circle,
                    color: Colors.blue,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Expanded(
              child: EasyRefresh(
                controller: refreshController,
                header: const MaterialHeader(),
                onRefresh: () => logic.refreshBarCodeStatus(
                  refresh: () => refreshController.finishRefresh(),
                ),
                child: Obx(()=>ListView.builder(
                  itemCount: state.barCodeList.length,
                  itemBuilder: (c, i) => _item(state.barCodeList[i]),
                )),
              ),
            ),
            Obx(() => Padding(
                  padding: const EdgeInsets.only(left: 10, right: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      textSpan(
                        hint: 'part_cross_docking_scanned'.tr,
                        text: state.barCodeList.length.toString(),
                      ),
                      textSpan(
                        hint: 'part_cross_docking_pallet_number'.tr,
                        text: state.palletNumber.value,
                      ),
                    ],
                  ),
                )),
            Row(
              children: [
                Expanded(
                  child: Obx(() => CombinationButton(
                        isEnabled: state.barCodeList.isNotEmpty,
                        text: 'part_cross_docking_clear'.tr,
                        combination: Combination.left,
                        click: () => askDialog(
                          content: 'part_cross_docking_clear_tips'.tr,
                          confirm: () => logic.clearBarCodeList(),
                        ),
                      )),
                ),
                Expanded(
                  child: Obx(
                    () => CombinationButton(
                      isEnabled: state.barCodeList.isNotEmpty,
                      text: 'part_cross_docking_submit'.tr,
                      combination: Combination.right,
                      click: () => logic.submit(
                        (msg) => checkWorkerDialog(
                          msg: msg,
                          success: (worker) => logic.getReport(worker: worker),
                        ),
                      ),
                    ),
                  ),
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
    Get.delete<PartCrossDockingLogic>();
    super.dispose();
  }
}

/// 越库记录项
///
/// 使用说明：[item] 为条码信息，[logic] 用于删除/复核操作。
class _PartCrossDockingItem extends StatelessWidget {
  final BarCodeInfo item;
  final PartCrossDockingLogic logic;

  const _PartCrossDockingItem({required this.item, required this.logic});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.only(left: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            item.isUsed ? Colors.red.shade100 : Colors.blue.shade100,
            Colors.green.shade50
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: item.isUsed ? Colors.red : Colors.blue,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: item.isUsed
                ? textSpan(
                    hint: 'part_cross_docking_scan_item_state'.tr,
                    hintColor: Colors.red,
                    text: item.code ?? '',
                    textColor: Colors.grey,
                  )
                : Text(
                    item.code ?? '',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.blue),
                  ),
          ),
          IconButton(
            onPressed: () => askDialog(
              content: 'part_cross_docking_scan_item_delete_tips'.tr,
              confirm: () => logic.deleteItem(item),
            ),
            icon: const Icon(
              Icons.delete_forever,
              color: Colors.red,
            ),
          )
        ],
      ),
    );
  }
}
