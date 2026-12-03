import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_no_label_stock_in_info.dart';
import 'package:jd_flutter/fun/warehouse/in/sap_no_label_stock_in/sap_no_label_stock_in_dialog.dart';
import 'package:jd_flutter/route.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';

import 'sap_no_label_stock_in_logic.dart';
import 'sap_no_label_stock_in_state.dart';

/// SAP 无标签入库页：不扫标签，直接按单据入库
///
/// 使用说明：作为独立路由打开；手工录入/选择物料后提交入库。
class SapNoLabelStockInPage extends StatefulWidget {
  const SapNoLabelStockInPage({super.key});

  @override
  State<SapNoLabelStockInPage> createState() => _SapNoLabelStockInPageState();
}

class _SapNoLabelStockInPageState extends State<SapNoLabelStockInPage> {
  final SapNoLabelStockInLogic logic = Get.put(SapNoLabelStockInLogic());
  final SapNoLabelStockInState state = Get.find<SapNoLabelStockInLogic>().state;

  var dispatchOrderController = TextEditingController();

  var materialController = TextEditingController();

  var dpcStartDate = DatePickerController(
    PickerType.startDate,
    saveKey: '${RouteConfig.sapNoLabelStockIn.name}${PickerType.startDate}',
  );

  var dpcEndDate = DatePickerController(
    PickerType.endDate,
    saveKey: '${RouteConfig.sapNoLabelStockIn.name}${PickerType.endDate}',
  );

  var opcProcess = OptionsPickerController(
    PickerType.sapProcessFlow,
    saveKey:
        '${RouteConfig.sapNoLabelStockIn.name}${PickerType.sapProcessFlow}',
  );
  var opcFactoryAndWarehouse = LinkOptionsPickerController(
    PickerType.sapFactoryWarehouse,
    saveKey:
        '${RouteConfig.sapNoLabelStockIn.name}${PickerType.sapFactoryWarehouse}',
  );

  Container _item(List<SapNoLabelStockInItemInfo> list) {
    return Container(
      margin: const EdgeInsets.only(left: 5, right: 5, bottom: 10),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          colors: [Colors.blue.shade200, Colors.white],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    textSpan(
                      hint: 'sap_no_label_stock_in_dispatch_order_no'.tr,
                      text: list[0].materialList[0].dispatchNumber ?? '',
                      textColor: Colors.red,
                    ),
                    Row(
                      children: [
                        expandedTextSpan(
                          fontSize: 12,
                          hint: 'sap_no_label_stock_in_dispatch_date'.tr,
                          text: list[0].materialList[0].dispatchDate ?? '',
                          textColor: Colors.blue.shade700,
                          isBold: false,
                        ),
                        expandedTextSpan(
                          fontSize: 12,
                          hint: 'sap_no_label_stock_in_report_date'.tr,
                          text: list[0].materialList[0].reportDate ?? '',
                          textColor: Colors.blue.shade700,
                          isBold: false,
                        ),
                      ],
                    )
                  ],
                ),
              ),
              Checkbox(
                value: list.every((v) => v.select),
                onChanged: (c) => setState(() {
                  for (var v in list) {
                    v.select = c!;
                  }
                }),
              ),
            ],
          ),
          const Divider(height: 10, color: Colors.black),
          for (var m in list)
            GestureDetector(
              onTap: () => modifyMaterialStockInQtyDialog(
                max: m.notReceivedQty,
                qty: m.pickQty(),
                callback: (qty) => logic.modifyMaterialStockInQty(qty, m),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  textSpan(
                    hint: 'sap_no_label_stock_in_material'.tr,
                    text:
                        '${m.materialList[0].materialName}(${m.materialList[0].materialCode})',
                    textColor: Colors.green.shade700,
                    isBold: false,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                expandedTextSpan(
                                  hint: 'sap_no_label_stock_in_type_body'.tr,
                                  text: m.materialList[0].typeBody ?? '',
                                  textColor: Colors.blue.shade700,
                                  isBold: false,
                                ),
                                textSpan(
                                  hint: 'sap_no_label_stock_in_unit'.tr,
                                  text: m.materialList[0].basicUnit ?? '',
                                  textColor: Colors.blue.shade700,
                                  isBold: false,
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                expandedTextSpan(
                                  hint:
                                      'sap_no_label_stock_in_wait_stock_in'.tr,
                                  text: m.notReceivedQty.toShowString(),
                                  isBold: false,
                                ),
                                expandedTextSpan(
                                  hint: 'sap_no_label_stock_in_stock_in'.tr,
                                  text: m.pickQty().toShowString(),
                                  isBold: false,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Checkbox(
                        value: m.select,
                        onChanged: (c) => setState(() => m.select = c!),
                      ),
                    ],
                  ),
                  const Divider(height: 10, color: Colors.black),
                ],
              ),
            )
        ],
      ),
    );
  }

  void _query() {
    logic.query(
      reportStartDate: dpcStartDate.getDateFormatSapYMD(),
      reportEndDate: dpcEndDate.getDateFormatSapYMD(),
      dispatchNumber: dispatchOrderController.text,
      materialCode: materialController.text,
      process: opcProcess.getPickItem().pickerId(),
      factory: opcFactoryAndWarehouse.getPickItem1().pickerId(),
      warehouse: opcFactoryAndWarehouse.getPickItem2().pickerId(),
    );
  }
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBodyWithBottomSheet(
      bottomSheet: [
        EditText(
          controller: dispatchOrderController,
          hint: 'sap_no_label_stock_in_dispatch_order_no_tips'.tr,
        ),
        EditText(
          controller: materialController,
          hint: 'sap_no_label_stock_in_material_code'.tr,
        ),
        DatePicker(pickerController: dpcStartDate),
        DatePicker(pickerController: dpcEndDate),
        OptionsPicker(pickerController: opcProcess),
        LinkOptionsPicker(pickerController: opcFactoryAndWarehouse),
      ],
      query: () => _query(),
      body: Obx(() => Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: state.orderList.length,
                  itemBuilder: (c, i) => _item(state.orderList[i]),
                ),
              ),
              if (state.orderList
                  .any((v) => v.any((v2) => v2.select && v2.pickQty() > 0)))
                SizedBox(
                  width: double.infinity,
                  child: CombinationButton(
                    text: 'sap_no_label_stock_in_submit_stock_in'.tr,
                    click: () => checkStockInHandoverDialog(
                      handoverCheck: (ln, ls, un, us, d) => logic.submitStockIn(
                        leaderNumber: ln,
                        leaderSignature: ls,
                        userNumber: un,
                        userSignature: us,
                        postingDate: d,
                        process: opcProcess.selectedId.value,
                        success: () => _query(),
                      ),
                    ),
                  ),
                ),
            ],
          )),
    );
  }

  @override
  void dispose() {
    Get.delete<SapNoLabelStockInLogic>();
    super.dispose();
  }
}
