import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/incoming_inspection_info.dart';
import 'package:jd_flutter/fun/warehouse/in/incoming_inspection/incoming_inspection_dialog.dart';
import 'package:jd_flutter/fun/warehouse/in/incoming_inspection/incoming_inspection_orders_view.dart';
import 'package:jd_flutter/route.dart';

import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';
import 'package:jd_flutter/widget/scanner.dart';

import 'incoming_inspection_logic.dart';
import 'incoming_inspection_state.dart';

/// 来料检验主页面：扫描/选择送货单并发起来料检验流程
///
/// 使用说明：作为独立路由打开；送货单按组展示，可继续添加物料后进入各状态处理页。
class IncomingInspectionPage extends StatefulWidget {
  const IncomingInspectionPage({super.key});

  @override
  State<IncomingInspectionPage> createState() => _IncomingInspectionPageState();
}

class _IncomingInspectionPageState extends State<IncomingInspectionPage> {
  final IncomingInspectionLogic logic = Get.put(IncomingInspectionLogic());
  final IncomingInspectionState state =
      Get.find<IncomingInspectionLogic>().state;
  var controller = TextEditingController();
  late Widget searchSheet;
  var companyController = OptionsPickerController(
    PickerType.sapCompany,
    saveKey: '${RouteConfig.incomingInspection.name}${PickerType.sapCompany}',
  );
  var factoryController = OptionsPickerController(
    PickerType.sapFactory,
    saveKey: '${RouteConfig.incomingInspection.name}${PickerType.sapFactory}',
  );
  var supplierController = OptionsPickerController(
    PickerType.sapSupplier,
    saveKey: '${RouteConfig.incomingInspection.name}${PickerType.sapSupplier}',
  );
  var tecDeliveryNo = TextEditingController();
  var tecMaterialCode = TextEditingController();

  Widget initSearch() => Container(
        padding:
            const EdgeInsets.only(left: 10, top: 20, right: 10, bottom: 20),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(15),
            topRight: Radius.circular(15),
          ),
          gradient: LinearGradient(
            colors: [Colors.grey.shade100, Colors.blue.shade100],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: OptionsPicker(pickerController: companyController),
                ),
                Expanded(
                  flex: 3,
                  child: OptionsPicker(pickerController: factoryController),
                ),
              ],
            ),
            OptionsPicker(pickerController: supplierController),
            EditText(
              controller: tecDeliveryNo,
              hint: 'incoming_inspection_delivery_no'.tr,
            ),
            EditText(
              controller: tecMaterialCode,
              hint: 'incoming_inspection_material_code'.tr,
            ),
            const SizedBox(height: 50),
            Row(
              children: [
                Expanded(
                  child: CombinationButton(
                    combination: Combination.left,
                    text: 'incoming_inspection_scan_order'.tr,
                    click: () => scannerDialog(
                      detect: (code) => logic.scanOrder(
                        deliveryNo: tecDeliveryNo.text,
                        materialCode: tecMaterialCode.text,
                        code: code,
                        success: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: CombinationButton(
                    combination: Combination.right,
                    text: 'incoming_inspection_query_delivery'.tr,
                    click: () => logic.query(
                      area: companyController.selectedId.value,
                      factory: factoryController.selectedId.value,
                      supplier: supplierController.selectedId.value,
                      deliveryNo: tecDeliveryNo.text,
                      materialCode: tecMaterialCode.text,
                      success: () => Navigator.pop(context),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      searchSheet = initSearch();
    });
    super.initState();
  }

  void _showSearch() {
    showSheet(
      bodyPadding: const EdgeInsets.all(0),
      context: context,
      body: searchSheet,
      scrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      actions: [
        IconButton(
          onPressed: () => _showSearch(),
          icon: const Icon(Icons.search),
        ),
        IconButton(
          onPressed: () {
            if(checkUserPermission('1051003')){
              Get.to(() => const IncomingInspectionOrdersPage());
            }else{
              errorDialog(content: 'incoming_inspection_no_inspection_permission_tips'.tr);
            }
          },
          icon: const Icon(Icons.menu),
        ),
      ],
      body: Column(
        children: [
          Expanded(
            child: Obx(() {
                  final items = <Widget>[
                    for (var item in state.deliveryList)
                      _InspectionDeliveryItem(
                        group: item,
                        logic: logic,
                      ),
                    for (var item in state.addMaterialList)
                      _InspectionAddMaterialItem(
                        item: item,
                        onDelete: () => logic.deleteMaterialItem(item),
                        onModify: () => logic.modifyMaterialItem(),
                      ),
                  ];
                  return ListView.builder(
                    padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
                    itemCount: items.length,
                    itemBuilder: (context, index) => items[index],
                  );
                }),
          ),
          Container(
            padding: const EdgeInsets.only(left: 5, right: 5),
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                overlayColor: Colors.white,
                backgroundColor: Colors.green,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(20)),
                ),
              ),
              onPressed: () => addOrModifyMaterialDialog(
                add: (item) => logic.addMaterialItem(item),
              ),
              child: const Icon(
                Icons.add,
                color: Colors.white,
                size: 40,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Obx(() => CombinationButton(
                      text: 'incoming_inspection_clean_delivery'.tr,
                      combination: Combination.left,
                      isEnabled: state.deliveryList.isNotEmpty ||
                          state.addMaterialList.isNotEmpty,
                      click: () => askDialog(
                        content: 'incoming_inspection_clean_delivery_tips'.tr,
                        confirm: () => logic.cleanDelivery(),
                      ),
                    )),
              ),
              Expanded(
                child: Obx(() => CombinationButton(
                      text: 'incoming_inspection_apply_inspection'.tr,
                      combination: Combination.right,
                      isEnabled: state.deliveryList.isNotEmpty ||
                          state.addMaterialList.isNotEmpty,
                      click: () => applyInspectionDialog(
                        submit: (worker) => logic.applyInspection(worker),
                      ),
                    )),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    Get.delete<IncomingInspectionLogic>();
    super.dispose();
  }
}

/// 送货单分组项（同一送货单下多条物料）
///
/// 使用说明：[group] 为分组数据，[logic] 用于联动刷新。
class _InspectionDeliveryItem extends StatefulWidget {
  final List<List<InspectionDeliveryInfo>> group;
  final IncomingInspectionLogic logic;

  const _InspectionDeliveryItem({required this.group, required this.logic});

  @override
  State<_InspectionDeliveryItem> createState() => _InspectionDeliveryItemState();
}

class _InspectionDeliveryItemState extends State<_InspectionDeliveryItem> {

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        initiallyExpanded: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
        title: textSpan(
          hint: 'incoming_inspection_order_no'.tr,
          text: widget.group.first.first.billNo ?? '',
          textColor: Colors.green,
        ),
        subtitle: textSpan(
          hint: 'incoming_inspection_delivery_qty'.tr,
          text: 'incoming_inspection_delivery_detail'.trArgs([
            widget.group.first.first.numPage.toString(),
            widget.logic.getItemQty(widget.group).toShowString(),
            widget.group.first.first.unitName ?? '',
          ]),
          textColor: Colors.green,
        ),
        leading: IconButton(
          onPressed: () => askDialog(
            content: 'incoming_inspection_delete_order_tips'.tr,
            confirm: () => widget.logic.deleteDeliveryOrder(widget.group),
          ),
          icon: const Icon(
            Icons.delete_forever,
            color: Colors.red,
          ),
        ),
        children: [
          for (var item in widget.group)
            _InspectionSubItem(
              item: item,
              logic: widget.logic,
            ),
        ],
      ),
    );
  }
}

/// 送货单分组内的物料子项
///
/// 使用说明：[item] 为同组物料列表，[logic] 用于操作。
class _InspectionSubItem extends StatefulWidget {
  final List<InspectionDeliveryInfo> item;
  final IncomingInspectionLogic logic;

  const _InspectionSubItem({required this.item, required this.logic});

  @override
  State<_InspectionSubItem> createState() => _InspectionSubItemState();
}

class _InspectionSubItemState extends State<_InspectionSubItem> {

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.green.shade50,
            Colors.blue.shade100,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue, width: 2),
      ),
      child: ExpansionTile(
        backgroundColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
        title: textSpan(
          maxLines: 2,
          hint: 'incoming_inspection_material'.tr,
          text: '(${widget.item.first.materialCode}) ${widget.item.first.materialName}'
              .allowWordTruncation(),
        ),
        subtitle: textSpan(
            hint: 'incoming_inspection_material_delivery_qty'.tr,
            text:
                '${widget.logic.getItemMaterialQty(widget.item).toShowString()} ${widget.item.first.unitName}'),
        leading: IconButton(
          onPressed: () => askDialog(
            content: 'incoming_inspection_delete_material_tips'.tr,
            confirm: () => widget.logic.deleteDeliveryMaterialGroupOrder(widget.item),
          ),
          icon: const Icon(
            Icons.delete_forever,
            color: Colors.red,
          ),
        ),
        children: [
          for (var subItem in widget.item)
            Column(
              children: [
                const Divider(indent: 10, endIndent: 10),
                InkWell(
                  onTap: () => modifySubItemMaterialDialog(
                      item: subItem, modify: () => widget.logic.modify()),
                  child: Row(
                    children: [
                      const SizedBox(width: 10),
                      Expanded(
                        child: textSpan(
                          hint: 'incoming_inspection_detail_delivery_qty'.tr,
                          text:
                              '${subItem.qty.toShowString()} ${subItem.unitName}',
                          textColor: Colors.black54,
                        ),
                      ),
                      IconButton(
                        onPressed: () => askDialog(
                          content: 'incoming_inspection_delete_item_tips'.tr,
                          confirm: () => widget.logic.deleteDeliveryItem(subItem),
                        ),
                        icon: const Icon(
                          Icons.delete_forever,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                )
              ],
            )
        ],
      ),
    );
  }
}

/// 「添加物料」按钮项
///
/// 使用说明：[item] 为当前送货单信息，点击后进入物料选择/扫码。
class _InspectionAddMaterialItem extends StatefulWidget {
  final InspectionDeliveryInfo item;
  final VoidCallback onDelete;
  final VoidCallback onModify;

  const _InspectionAddMaterialItem({
    required this.item,
    required this.onDelete,
    required this.onModify,
  });

  @override
  State<_InspectionAddMaterialItem> createState() => _InspectionAddMaterialItemState();
}

class _InspectionAddMaterialItemState extends State<_InspectionAddMaterialItem> {

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => addOrModifyMaterialDialog(
        item: widget.item,
        modify: () => widget.onModify(),
      ),
      child: Container(
        padding: const EdgeInsets.all(5),
        margin: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.green.shade50,
              Colors.blue.shade100,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.blue, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            textSpan(
              hint: 'incoming_inspection_material'.tr,
              text: widget.item.materialName.allowWordTruncation(),
              maxLines: 3,
            ),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      textSpan(
                        hint: 'incoming_inspection_order_no'.tr,
                        text: widget.item.billNo ?? '',
                        textColor: Colors.black54,
                      ),
                      textSpan(
                        hint: 'incoming_inspection_delivery_detail_tips'.tr,
                        text: 'incoming_inspection_delivery_detail'.trArgs([
                          widget.item.numPage.toString(),
                          widget.item.qty.toShowString(),
                          widget.item.unitName ?? '',
                        ]),
                        textColor: Colors.black54,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => askDialog(
                    content: 'incoming_inspection_delete_item_tips'.tr,
                    confirm: () => widget.onDelete(),
                  ),
                  icon: const Icon(
                    Icons.delete_forever,
                    color: Colors.red,
                  ),
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}
