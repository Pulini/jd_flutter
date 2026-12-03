import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_picking_scan_info.dart';
import 'package:jd_flutter/fun/warehouse/out/sap_packing_scan/sap_packing_scan_logic.dart';
import 'package:jd_flutter/fun/warehouse/out/sap_packing_scan/sap_packing_scan_state.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';


/// SAP 包装扫描-送货单列表页：选择送货单进入包装扫描
///
/// 使用说明：作为独立路由打开；点击列表项回传所选送货单。
class SapPackingDeliveryOrderListPage extends StatefulWidget {
  const SapPackingDeliveryOrderListPage({super.key});

  @override
  State<SapPackingDeliveryOrderListPage> createState() =>
      _SapPackingDeliveryOrderListPageState();
}

class _SapPackingDeliveryOrderListPageState
    extends State<SapPackingDeliveryOrderListPage> {
  final SapPackingScanLogic logic = Get.find<SapPackingScanLogic>();
  final SapPackingScanState state = Get.find<SapPackingScanLogic>().state;

  void _modifyDateDialog(PickingScanDeliveryOrderInfo data) {
    var postingDate = DateTime.parse(data.orderDate ?? '');
    var epcDate = DatePickerController(
      PickerType.date,
      initDate: postingDate.millisecondsSinceEpoch,
      firstDate: postingDate,
      lastDate:
          DateTime(postingDate.year, postingDate.month + 1, postingDate.day),
      buttonName: 'sap_packing_scan_posting_date'.tr,
    );
    Get.dialog(
      PopScope(
          canPop: true,
          child: AlertDialog(
            contentPadding: const EdgeInsets.only(left: 10, right: 10),
            title: Text('sap_packing_scan_modify_delivery_date'.tr),
            content: SizedBox(
              width: 300,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding:
                        const EdgeInsets.only(left: 10, top: 20, bottom: 10),
                    child: textSpan(hint: 'sap_packing_scan_delivery_no_colon'.tr, text: data.orderNo ?? ''),
                  ),
                  DatePicker(pickerController: epcDate),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => logic.modifyDeliveryOrderDate(
                  deliveryOrderNo: data.orderNo ?? '',
                  modifyDate: epcDate.getDateFormatYMD(),
                  callback: () => Get.back(),
                ),
                child: Text('sap_packing_scan_submit_modify'.tr),
              ),
              TextButton(
                onPressed: () => Get.back(),
                child: Text(
                  'dialog_default_cancel'.tr,
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
            ],
          )),
    );
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: 'sap_packing_scan_delivery_order_list'.tr,
      body: Padding(
        padding: const EdgeInsets.only(left: 10, right: 10),
        child: Column(children: [
          CupertinoSearchTextField(
            decoration: BoxDecoration(
              color: Colors.white54,
              borderRadius: BorderRadius.circular(20),
            ),
            placeholder: 'sap_packing_scan_delivery_search_placeholder'.tr,
            onChanged: (v) => state.deliveryOrderSearchText.value = v,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Obx(() {
              var showData = logic.getDeliveryOrders();
              return ListView.builder(
                itemCount: showData.length,
                itemBuilder: (c, i) => GestureDetector(
                  onTap: () => _modifyDateDialog(showData[i]),
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.all(7),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        expandedTextSpan(
                          hint: 'sap_packing_scan_delivery_no_colon'.tr,
                          text: showData[i].orderNo ?? '',
                        ),
                        textSpan(
                          hint: 'sap_packing_scan_posting_date_colon'.tr,
                          text: showData[i].orderDate ?? '',
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          )
        ]),
      ),
    );
  }
}
