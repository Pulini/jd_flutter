import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/fun/warehouse/manage/warehouse_allocation/warehouse_allocation_logic.dart';
import 'package:jd_flutter/route.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';
import 'package:jd_flutter/widget/scanner.dart';

/// 仓库调拨页：选择调出/调入仓库并提交调拨
///
/// 使用说明：作为独立路由打开；调拨前会校验仓库是否相同并提示。
class WarehouseAllocationPage extends StatefulWidget {
  const WarehouseAllocationPage({super.key});

  @override
  State<WarehouseAllocationPage> createState() =>
      _WarehouseAllocationPageState();
}

class _WarehouseAllocationPageState extends State<WarehouseAllocationPage> {
  final logic = Get.put(WarehouseAllocationLogic());
  final state = Get.find<WarehouseAllocationLogic>().state;

  //出仓库
  var outStockList = LinkOptionsPickerController(
    PickerType.mesStockList,
    saveKey: '${RouteConfig.warehouseAllocation.name}${'outStockList'}',
  );

  //入仓库
  var onStockList = LinkOptionsPickerController(
    PickerType.mesStockList,
    saveKey: '${RouteConfig.warehouseAllocation.name}${'onStockList'}',
  );

  var tecCode=TextEditingController();
  @override
  Widget build(BuildContext context) {
    return pageBody(
      actions: [
        Padding(
          padding: const EdgeInsets.only(top: 10, right: 30),
          child: InkWell(
            child: Text('warehouse_allocation_clean'.tr),
            onTap: () {
              askDialog(
                title: 'dialog_default_title_information'.tr,
                content: 'warehouse_allocation_clean_code'.tr,
                confirm: () {
                  state.clearData();
                },
              );
            },
          ),
        )
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: EditText(
                  hint: 'warehouse_allocation_input'.tr,
                controller: tecCode,
                ),
              ),
              CombinationButton(
                text: 'warehouse_allocation_manually_add'.tr,
                click: () =>state.addCode(tecCode.text)
                ,
              ),
            ],
          ),
          Expanded(
            child: Obx(
              () => ListView.builder(
                padding: const EdgeInsets.only(left: 5, right: 5),
                itemCount: state.dataList.length,
                itemBuilder: (context, index) => GestureDetector(
                    onLongPress: () => logic.deleteCode(index),
                    child: Container(
                      padding: const EdgeInsets.only(
                          left: 5, top: 3, right: 3, bottom: 3),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.blue, width: 1),
                          borderRadius: BorderRadius.circular(5)),
                      child: Text(
                        state.dataList[index].code.toString(),
                      ),
                    )),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(
              left: 10,
            ),
            child: Obx(() => Text(
                  'warehouse_allocation_scan'.tr +
                      state.dataList.length.toString() +
                      'warehouse_allocation_strip'.tr,
                  style: const TextStyle(color: Colors.red),
                )),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 10, right: 10),
            child: Row(
              children: [
                Text('warehouse_allocation_out_of_warehouse'.tr),
                Expanded(
                  child: LinkOptionsPicker(
                    pickerController: outStockList,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 10, right: 10),
            child: Row(
              children: [
                 Text('warehouse_allocation_entering_the_warehouse'.tr),
                Expanded(
                  child: LinkOptionsPicker(pickerController: onStockList),
                ),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: CombinationButton(
              text: 'warehouse_allocation_submit'.tr,
              click: () => logic.goReport(
                onStockId: onStockList.getPickItem2().pickerId(),
                outStockId: outStockList.getPickItem2().pickerId(),
              ),
            ),
          )
        ],
      ),
    );
  }

  @override
  void initState() {
    pdaScanner(
      scan: (code) => state.addCode(code),
    );
    super.initState();
  }

  @override
  void dispose() {
    tecCode.dispose();
    Get.delete<WarehouseAllocationLogic>();
    super.dispose();
  }
}
