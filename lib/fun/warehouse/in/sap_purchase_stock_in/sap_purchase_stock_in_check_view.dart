import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_purchase_stock_in_info.dart';
import 'package:jd_flutter/fun/warehouse/in/sap_purchase_stock_in/sap_purchase_stock_in_dialog.dart';
import 'package:jd_flutter/fun/warehouse/in/sap_purchase_stock_in/sap_purchase_stock_in_logic.dart';
import 'package:jd_flutter/fun/warehouse/in/sap_purchase_stock_in/sap_purchase_stock_in_state.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/custom_widget.dart';

/// SAP 采购入库-送货单核对页：核对送货单与实际收货
///
/// 使用说明：作为独立路由打开；核对通过后回到入库页继续提交。
class SapPurchaseStockInCheckPage extends StatefulWidget {
  const SapPurchaseStockInCheckPage({super.key});

  @override
  State<SapPurchaseStockInCheckPage> createState() =>
      _SapPurchaseStockInCheckPageState();
}

class _SapPurchaseStockInCheckPageState
    extends State<SapPurchaseStockInCheckPage> {
  final SapPurchaseStockInLogic logic = Get.find<SapPurchaseStockInLogic>();
  final SapPurchaseStockInState state =
      Get.find<SapPurchaseStockInLogic>().state;
  int index = Get.arguments['index'];

  Container _item(SapPurchaseStockInInfo info) {
    var controller = TextEditingController(text: info.editQty.toShowString());
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textSpan(
            hint: 'sap_purchase_stock_in_check_material'.tr,
            text: '(${info.materialCode})${info.materialDescription}',
            textColor: Colors.red,
          ),
          const SizedBox(height: 10),
          textSpan(
            hint: 'sap_purchase_stock_in_check_purchase_no'.tr,
            text: '${info.purchaseOrder}-${info.purchaseOrderLineItem}',
            isBold: false,
            hintColor: Colors.grey.shade700,
          ),
          Row(
            children: [
              expandedTextSpan(
                hint: 'sap_purchase_stock_in_check_delivery_qty'.tr,
                isBold: false,
                hintColor: Colors.grey.shade700,
                text: info.qty.toShowString(),
              ),
              Expanded(
                child: Row(
                  children: [
                    Text(
                      'sap_purchase_stock_in_check_check_qty'.tr,
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    SizedBox(
                      width: 80,
                      height: 35,
                      child: TextField(
                        textAlign: TextAlign.center,
                        controller: controller,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp("[0-9.]")),
                        ],
                        onChanged: (v) => info.editQty = v.toDoubleTry(),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.only(
                            top: 0,
                            bottom: 0,
                            left: 10,
                            right: 10,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade300,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: const BorderSide(
                              color: Colors.transparent,
                            ),
                          ),
                          border: const OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(30)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              textSpan(
                hint: 'sap_purchase_stock_in_check_piece_qty'.tr,
                isBold: false,
                hintColor: Colors.grey.shade700,
                text: info.numPage.toString(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => pageBody(
          title: 'sap_purchase_stock_in_check_delivery_order_verify'.tr,
          actions: [
            TextButton(
              onPressed: () => checkSaveDialog(
                factoryNumber: state.orderList[index][0].factory ?? '',
                location: state.orderList[index][0].location ?? '',
                callback: (location, inspector) {
                  logic.saveDeliveryCheck(
                    location: location,
                    inspector: inspector,
                    list: state.orderList[index],
                  );
                },
              ),
              child: Text('sap_purchase_stock_in_check_submit'.tr),
            )
          ],
          body: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: state.orderList[index].length,
            itemBuilder: (c, i) => _item(state.orderList[index][i]),
          ),
        ));
  }
}
