import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/fun/warehouse/in/purchase_order_warehousing/purchase_order_warehousing_logic.dart';
import 'package:jd_flutter/fun/warehouse/in/purchase_order_warehousing/purchase_order_warehousing_state.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';

/// 采购订单入库-标签绑定明细页
///
/// 使用说明：作为独立路由打开；展示待绑定标签与库位/工号录入，确认后提交绑定。
class PurchaseOrderWarehousingBindingLabelDetailPage extends StatefulWidget {
  const PurchaseOrderWarehousingBindingLabelDetailPage({super.key});

  @override
  State<PurchaseOrderWarehousingBindingLabelDetailPage> createState() =>
      _PurchaseOrderWarehousingBindingLabelDetailPageState();
}

class _PurchaseOrderWarehousingBindingLabelDetailPageState
    extends State<PurchaseOrderWarehousingBindingLabelDetailPage> {
  final PurchaseOrderWarehousingLogic logic =
      Get.find<PurchaseOrderWarehousingLogic>();
  final PurchaseOrderWarehousingState state =
      Get.find<PurchaseOrderWarehousingLogic>().state;

  String saveLocation =
      spGet(spSavePurchaseOrderWarehousingBindingLabelLocation) ?? '';
  late OptionsPickerController locationController;
  var postDate = DatePickerController(PickerType.date,
      buttonName: 'delivery_order_dialog_post_date'.tr);

  @override
  Widget build(BuildContext context) {
    var materialList = logic.getScannedMaterialsInfo();
    return pageBody(
      title: 'purchase_order_warehousing_label_detail_title'.tr,
      actions: [
        CombinationButton(
          text: 'purchase_order_warehousing_confirm_submit'.tr,
          click: () => askDialog(
            content: 'purchase_order_warehousing_confirm_submit_label_tips'.tr,
            confirm: () => Get.back(result: true),
          ),
        )
      ],
      body: Column(
        children: [
          OptionsPicker(pickerController: locationController),
          DatePicker(pickerController: postDate),
          Container(
            margin: const EdgeInsets.only(left: 10, right: 10),
            child: Row(
              children: [
                ExpandedFrameText(
                  text: 'purchase_order_warehousing_material'.tr,
                  isBold: true,
                  textColor: Colors.white,
                  borderColor: Colors.black,
                  backgroundColor: Colors.blue,
                ),
                SizedBox(
                  width: 100,
                  child: FrameText(
                    text: 'purchase_order_warehousing_quantity'.tr,
                    isBold: true,
                    textColor: Colors.white,
                    borderColor: Colors.black,
                    backgroundColor: Colors.blue,
                    alignment: Alignment.centerRight,
                  ),
                )
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(left: 10, right: 10),
              itemCount: materialList.length,
              itemBuilder: (c, i) => _item(materialList[i], Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _item(List<String> item, Color bkg) =>
      _PurchaseOrderBindingLabelDetailItem(item: item);
}

/// 标签明细项
///
/// 使用说明：[item] 为标签字段字符串列表。
class _PurchaseOrderBindingLabelDetailItem extends StatelessWidget {
  final List<String> item;

  const _PurchaseOrderBindingLabelDetailItem({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ExpandedFrameText(
          text: item[0],
          borderColor: Colors.black,
          backgroundColor: Colors.white,
        ),
        SizedBox(
          width: 100,
          child: FrameText(
            text: item[1],
            borderColor: Colors.black,
            backgroundColor: Colors.white,
            alignment: Alignment.centerRight,
          ),
        )
      ],
    );
  }
}
