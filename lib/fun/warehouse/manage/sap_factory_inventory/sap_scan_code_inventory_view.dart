import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/fun/warehouse/manage/sap_factory_inventory/sap_scan_code_inventory_detail_view.dart';
import 'package:jd_flutter/route.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';
import 'package:jd_flutter/widget/scanner.dart';
import 'package:jd_flutter/widget/signature_page.dart';

import '../../../../bean/http/response/sap_scan_code_inventory_info.dart';
import 'sap_factory_inventory_logic.dart';
import 'sap_factory_inventory_state.dart';

/// SAP 扫码盘点页：扫描托盘码盘点库存
///
/// 使用说明：作为独立路由打开；扫描后进入明细确认实盘数量。
class SapScanCodeInventoryPage extends StatefulWidget {
  const SapScanCodeInventoryPage({super.key});

  @override
  State<SapScanCodeInventoryPage> createState() =>
      _SapScanCodeInventoryPageState();
}

class _SapScanCodeInventoryPageState extends State<SapScanCodeInventoryPage> {
  final SapScanCodeInventoryLogic logic = Get.put(SapScanCodeInventoryLogic());
  final SapScanCodeInventoryState state =
      Get.find<SapScanCodeInventoryLogic>().state;
  var factoryWarehouseController = LinkOptionsPickerController(
    PickerType.sapFactoryWarehouse,
    saveKey:
        '${RouteConfig.sapScanCodeInventory.name}${PickerType.sapFactoryWarehouse}',
  );
  var tecArea = TextEditingController();

  void _queryOrder() {
    logic.queryInventoryOrder(
      isScan: true,
      factory: factoryWarehouseController.getPickItem1().pickerId(),
      warehouse: factoryWarehouseController.getPickItem2().pickerId(),
      area: tecArea.text,
    );
  }

  @override
  void initState() {
    pdaScanner(scan: (code) => logic.scanCode(code));
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBodyWithBottomSheet(
      bottomSheet: [
        EditText(
          hint: 'sap_inventory_area'.tr,
          controller: tecArea,
        ),
        LinkOptionsPicker(pickerController: factoryWarehouseController),
        Obx(() => RadioGroup(
              groupValue: state.orderType.value,
              onChanged: (v) => state.orderType.value = v!,
              child: Row(
                children: [
                  Expanded(
                    child: RadioListTile(
                      title: Text('sap_inventory_null'.tr),
                      value: '',
                    ),
                  ),
                  Expanded(
                    child: RadioListTile(
                      title: Text('sap_inventory_first_count'.tr),
                      value: '10',
                    ),
                  ),
                  Expanded(
                    child: RadioListTile(
                      title: Text('sap_inventory_second_count'.tr),
                      value: '11',
                    ),
                  ),
                ],
              ),
            )),
      ],
      query: () => _queryOrder(),
      body: Column(
        children: [
          Expanded(
            child: Obx(() => ListView.builder(
                  itemCount: state.palletList.length,
                  padding: const EdgeInsets.all(10),
                  itemBuilder: (c, i) =>
                      _ScanCodePalletItem(
                        data: state.palletList[i],
                        index: i,
                        screenWidth: getScreenSize().width - 20,
                      ),
                )),
          ),
          Obx(() => state.palletList
                  .every((v) => v.every((v2) => !v2.isSelected.value))
              ? Container()
              : SizedBox(
                  width: double.infinity,
                  child: CombinationButton(
                    text: 'sap_inventory_submit'.tr,
                    click: () => Get.to(
                      () => SignatureWithWorkerNumberPage(
                        hint: 'sap_inventory_worker_number'.tr,
                        callback: (worker, image) => logic.submitScanInventory(
                          workerInfo: worker,
                          signature: image,
                          finish: () => _queryOrder(),
                        ),
                      ),
                    ),
                  ),
                ))
        ],
      ),
    );
  }

  @override
  void dispose() {
    Get.delete<SapScanCodeInventoryLogic>();
    super.dispose();
  }
}

/// 扫码盘点托盘项
///
/// 使用说明：[data] 为托盘数据集合，[index] 为行号，[screenWidth] 用于列宽自适应。
class _ScanCodePalletItem extends StatelessWidget {
  final List<InventoryPalletInfo> data;
  final int index;
  final double screenWidth;

  const _ScanCodePalletItem({
    required this.data,
    required this.index,
    required this.screenWidth,
  });

  @override
  Widget build(BuildContext context) {
    bool isScannedAll = data.every((v) => v.isSelected.value);
    int scanned = data.where((v) => v.isSelected.value).length;
    return Column(
      children: [
        InkWell(
          onTap: () => Get.to(
            () => const SapScanCodeInventoryDetailPage(),
            arguments: {'index': index},
          ),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(5),
                topRight: Radius.circular(5),
              ),
            ),
            child: Row(
              children: [
                expandedTextSpan(
                  flex: 2,
                  hint: 'sap_inventory_pallet'.tr,
                  isBold: isScannedAll,
                  text: data[0].palletNumber ?? '',
                  textColor: Colors.green.shade700,
                ),
                expandedTextSpan(
                  hint: 'sap_inventory_label_qty'.tr,
                  isBold: isScannedAll,
                  text: data.length.toString(),
                  textColor: isScannedAll ? Colors.blue : Colors.black87,
                ),
                expandedTextSpan(
                  hint: 'sap_inventory_inventory_qty'.tr,
                  isBold: isScannedAll,
                  text: scanned.toString(),
                  textColor: isScannedAll ? Colors.blue : Colors.red,
                ),
              ],
            ),
          ),
        ),
        Row(
          children: [
            AnimatedContainer(
              margin: const EdgeInsets.only(bottom: 10),
              height: 5,
              width: screenWidth * (scanned / data.length),
              curve: Curves.easeInOut,
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: const Radius.circular(5),
                  bottomRight:
                      isScannedAll ? const Radius.circular(5) : Radius.zero,
                ),
                color: Colors.blue,
              ),
            ),
            AnimatedContainer(
              margin: const EdgeInsets.only(bottom: 10),
              height: 5,
              width: screenWidth * ((data.length - scanned) / data.length),
              curve: Curves.easeInOut,
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft:
                      scanned == 0 ? const Radius.circular(5) : Radius.zero,
                  bottomRight: const Radius.circular(5),
                ),
                color: Colors.grey.shade400,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
