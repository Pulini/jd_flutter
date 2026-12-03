import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/property_info.dart';
import 'package:jd_flutter/route.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';
import 'package:jd_flutter/widget/scanner.dart';
import 'property_logic.dart';

/// 资产管理列表页：查询资产并进入详情
///
/// 使用说明：作为独立路由打开；页面内使用 `WiFiManager` 做网络环境判断。
class PropertyPage extends StatefulWidget {
  const PropertyPage({super.key});

  @override
  State<PropertyPage> createState() => _PropertyPageState();
}

class _PropertyPageState extends State<PropertyPage>
    with SingleTickerProviderStateMixin {
  final logic = Get.put(PropertyLogic());
  final state = Get.find<PropertyLogic>().state;
  var tecPropertyNumber = TextEditingController();
  var tecPropertyName = TextEditingController();
  var tecSerialNumber = TextEditingController();
  var tecInvoiceNumber = TextEditingController();
  var tecName = TextEditingController();
  var tecWorkerNumber = TextEditingController();

  //tab控制器
  late TabController tabController = TabController(length: 3, vsync: this);

  //日期选择器的控制器
  var pickerControllerStartDate = DatePickerController(
    PickerType.startDate,
    saveKey: '${RouteConfig.property.name}${PickerType.startDate}',
  )..firstDate = DateTime(1993, 1, 1);

  //日期选择器的控制器
  var pickerControllerEndDate = DatePickerController(
    PickerType.endDate,
    saveKey: '${RouteConfig.property.name}${PickerType.endDate}',
  );

  GestureDetector _item(PropertyInfo data) {
    return GestureDetector(
      onTap: () => logic.getPropertyDetail(data.interID ?? -1),
      child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(5),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: Text(
                      '${data.name}<${data.number}>',
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (data.visitedNum == 0)
                    Text(
                      'property_item_hint'.tr,
                      style: const TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              SizedBox(
                height: 20,
                child: Row(
                  children: [
                    Text(
                      'property_item_hint1'.tr,
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        data.sapInvoiceNo ?? '',
                        style: TextStyle(
                          color: Colors.blue[900],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Checkbox(
                      value: data.isChecked,
                      onChanged: (checked) {
                        if (checked != null) {
                          data.isChecked = checked;
                          state.propertyList.refresh();
                        }
                      },
                    )
                  ],
                ),
              ),
              Row(
                children: [
                  Text('property_item_hint3'.tr),
                  Text(
                    data.address ?? '',
                    style: const TextStyle(color: Colors.green),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('property_item_hint2'.tr),
                  Expanded(
                    flex: 1,
                    child: Text(
                      data.custodianName ?? '',
                      style: const TextStyle(color: Colors.green),
                    ),
                  ),
                  Text('property_item_hint4'.tr),
                  Text('${data.labelPrintQty}'),
                ],
              ),
            ],
          )),
    );
  }

  ListView listView(String status) {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount:
          state.propertyList.where((v) => v.processStatus == status).length,
      itemBuilder: (BuildContext context, int index) => _item(state.propertyList
          .where((v) => v.processStatus == status)
          .toList()[index]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return pageBodyWithBottomSheet(
      bottomSheet: [
        EditText(
          hint: 'property_query_et_property_number'.tr,
          controller: tecPropertyNumber,
        ),
        EditText(
          hint: 'property_query_et_property_name'.tr,
          controller: tecPropertyName,
        ),
        EditText(
          hint: 'property_query_et_serial_number'.tr,
          controller: tecSerialNumber,
        ),
        EditText(
          hint: 'property_query_et_invoice_number'.tr,
          controller: tecInvoiceNumber,
        ),
        Row(
          children: [
            Expanded(
                flex: 2,
                child: EditText(
                  hint: 'property_query_et_name'.tr,
                  controller: tecName,
                )),
            Expanded(
                flex: 2,
                child: EditText(
                  hint: 'property_query_et_worker_number'.tr,
                  controller: tecWorkerNumber,
                )),
            Expanded(
                flex: 1,
                child: TextButton(onPressed: (){
                  Get.to(() => const Scanner())?.then((v) {
                    if (v != null) {
                      logic.getPropertyDetail(logic.interceptId(v));
                    }
                  });
                }, child: Text('property_query_scan'.tr))),
          ],
        ),
        DatePicker(pickerController: pickerControllerStartDate),
        DatePicker(pickerController: pickerControllerEndDate),
      ],
      query: () => logic.queryProperty(
        propertyNumber: tecPropertyNumber.text,
        propertyName: tecPropertyName.text,
        serialNumber: tecSerialNumber.text,
        invoiceNumber: tecInvoiceNumber.text,
        name: tecName.text,
        workerNumber: tecWorkerNumber.text,
        startDate: pickerControllerStartDate.getDateFormatYMD(),
        endDate: pickerControllerEndDate.getDateFormatYMD(),
      ),
      body: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: TabBar(
            controller: tabController,
            dividerColor: Colors.blueAccent,
            indicatorColor: Colors.blueAccent,
            labelColor: Colors.blueAccent,
            unselectedLabelColor: Colors.grey,
            overlayColor: WidgetStateProperty.all(Colors.transparent),
            tabs: [
              Tab(text: 'property_tab_type_1'.tr),
              Tab(text: 'property_tab_type_2'.tr),
              Tab(text: 'property_tab_type_3'.tr)
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: Obx(() => TabBarView(
                      controller: tabController,
                      children: [
                        listView('2'),
                        listView('0'),
                        listView('1'),
                      ],
                    )),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 2, right: 2, bottom: 15),
                child: CombinationButton(
                  text: 'property_bt_print'.tr,
                  click: () => logic.printLabel(tabController.index),
                ),
              ),
            ],
          )),
    );
  }

  @override
  void dispose() {
    tabController.dispose();
    tecPropertyNumber.dispose();
    tecPropertyName.dispose();
    tecSerialNumber.dispose();
    tecInvoiceNumber.dispose();
    tecName.dispose();
    tecWorkerNumber.dispose();
    Get.delete<PropertyLogic>();
    super.dispose();
  }
}
