import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_picking_info.dart';
import 'package:jd_flutter/fun/warehouse/in/sap_put_on_shelves/sap_put_on_shelves_scan_view.dart';
import 'package:jd_flutter/route.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';
import 'package:jd_flutter/widget/scanner.dart';

import 'sap_put_on_shelves_logic.dart';
import 'sap_put_on_shelves_state.dart';

/// SAP 上架页：查看待上架数据并进入扫码上架
///
/// 使用说明：作为独立路由打开；上架完成后刷新列表。
class SapPutOnShelvesPage extends StatefulWidget {
  const SapPutOnShelvesPage({super.key});

  @override
  State<SapPutOnShelvesPage> createState() => _SapPutOnShelvesPageState();
}

class _SapPutOnShelvesPageState extends State<SapPutOnShelvesPage> {
  final SapPutOnShelvesLogic logic = Get.put(SapPutOnShelvesLogic());
  final SapPutOnShelvesState state = Get.find<SapPutOnShelvesLogic>().state;
  var refreshController = EasyRefreshController(controlFinishRefresh: true);
  late LinkOptionsPickerController factoryWarehouseController;

  GestureDetector _item(List<List<PalletDetailItem1Info>> pallet) {
    return GestureDetector(
      onTap: () => logic.scanCode(
        code: pallet[0][0].palletNumber ?? '',
        warehouse: factoryWarehouseController.getPickItem2().pickerId(),
        goScan: (index, warehouse) => _goScan(index, warehouse),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                textSpan(
                  hint: 'sap_put_on_shelves_pallet_no'.tr,
                  text: pallet[0][0].palletNumber ?? '',
                  textColor: Colors.red,
                ),
                textSpan(
                  hint: 'sap_put_on_shelves_type_body'.tr,
                  text: pallet[0][0].typeBody ?? '',
                  textColor: Colors.red,
                )
              ],
            ),
            const Divider(height: 10, color: Colors.black),
            for (var material in pallet) ...[
              Row(
                children: [
                  expandedTextSpan(
                    hint: 'sap_put_on_shelves_material'.tr,
                    text: material[0].materialName ?? '',
                    isBold: false,
                    textColor: Colors.blue.shade900,
                  ),
                  Text(
                    '${material.map((v) => v.quantity ?? 0).reduce((a, b) => a.add(b)).toShowString()}${material[0].unit}',
                    style: TextStyle(color: Colors.green.shade700),
                  )
                ],
              ),
              Divider(height: 5, color: Colors.grey.shade300),
            ]
          ],
        ),
      ),
    );
  }

  void _goScan(int index, String warehouse) {
    Get.to(
      () => const SapPutOnShelvesScanPage(),
      arguments: {'index': index, 'warehouse': warehouse},
    )?.then((v) {
      if (v != null && v as bool) {
        logic.refreshLabelList(
            warehouse: warehouse,
            refresh: () {
              refreshController.finishRefresh();
              refreshController.resetFooter();
            });
      }
      initScan();
    });
  }

  void initScan() {
    pdaScanner(
      scan: (code) => logic.scanCode(
        code: code,
        warehouse: factoryWarehouseController.getPickItem2().pickerId(),
        goScan: (index, warehouse) => _goScan(index, warehouse),
      ),
    );
  }

  @override
  void initState() {
    initScan();
    factoryWarehouseController = LinkOptionsPickerController(
        PickerType.sapFactoryWarehouse,
        saveKey:
            '${RouteConfig.sapPutOnShelves.name}${PickerType.sapFactoryWarehouse}',
        onSelected: (pi1, pi2) {
      refreshController.callRefresh();
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      body: Column(
        children: [
          LinkOptionsPicker(pickerController: factoryWarehouseController),
          Expanded(
            child: EasyRefresh(
              controller: refreshController,
              header: const MaterialHeader(),
              onRefresh: () => logic.refreshLabelList(
                warehouse: factoryWarehouseController.getPickItem2().pickerId(),
                refresh: () {
                  refreshController.finishRefresh();
                  refreshController.resetFooter();
                },
              ),
              child: Obx(() => ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: state.labelList.length,
                    itemBuilder: (context, index) =>
                        _item(state.labelList[index]),
                  )),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    Get.delete<SapPutOnShelvesLogic>();
    super.dispose();
  }
}
