import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/fun/warehouse/in/delivery_order/delivery_order_logic.dart';
import 'package:jd_flutter/fun/warehouse/in/delivery_order/delivery_order_state.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';

/// 送货单标签绑定明细页：展示待绑定的标签与库位/工号录入
///
/// 使用说明：作为独立路由打开，数据由 `DeliveryOrderLogic` 提供；
/// 页面内含库位选择器（`OptionsPickerController`）与工号输入框，确认后提交绑定。
class LabelDetailPage extends StatefulWidget {
  const LabelDetailPage({super.key});

  @override
  State<LabelDetailPage> createState() => LabelDetailPageState();
}

/// 标签绑定明细页状态：维护库位选择器、工号输入与标签列表
class LabelDetailPageState extends State<LabelDetailPage> {
  final DeliveryOrderLogic logic = Get.find<DeliveryOrderLogic>();
  final DeliveryOrderState state = Get.find<DeliveryOrderLogic>().state;
  String saveLocation = spGet(spSaveDeliveryOrderBindingLabelLocation) ?? '';
  String saveUserNumber =
      spGet(spSaveDeliveryOrderBindingLabelUserNumber) ?? '';
  late OptionsPickerController locationController;
  late TextEditingController workerNumberController;

  void _submit() {
    spSave(
      spSaveDeliveryOrderBindingLabelLocation,
      locationController.selectedId.value,
    );
    spSave(
      spSaveDeliveryOrderBindingLabelUserNumber,
      workerNumberController.text,
    );
    Get.back(result: [
      locationController.selectedId.value,
      workerNumberController.text,
    ]);
  }

  @override
  void initState() {
    state.canSubmitLabelBinding.value = saveUserNumber.isNotEmpty;
    locationController = OptionsPickerController(
      PickerType.ghost,
      buttonName: 'delivery_order_dialog_location'.tr,
      dataList: () =>
          getStorageLocationList(state.orderItemInfo[0].factoryNO ?? ''),
      initId: saveLocation,
    );
    workerNumberController = TextEditingController(text: saveUserNumber);
    super.initState();
  }

  @override
  void dispose() {
    workerNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var materialList = logic.getScannedMaterialsInfo();
    return pageBody(
      title: 'delivery_order_label_check_detail_title'.tr,
      body: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OptionsPicker(pickerController: locationController),
              ),
              Container(
                margin: const EdgeInsets.all(5),
                width: 220,
                height: 40,
                child: TextField(
                  controller: workerNumberController,
                  onChanged: (v) =>
                      state.canSubmitLabelBinding.value = v.isNotEmpty,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.only(
                      top: 0,
                      bottom: 0,
                      left: 15,
                      right: 10,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade300,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: const BorderSide(
                        color: Colors.transparent,
                      ),
                    ),
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                    ),
                    labelText: 'delivery_order_label_check_detail_inspector'.tr,
                    prefixIcon: IconButton(
                      onPressed: () {
                        workerNumberController.clear();
                        state.canSubmitLabelBinding.value = false;
                      },
                      icon: const Icon(
                        Icons.replay_circle_filled,
                        color: Colors.red,
                      ),
                    ),
                    suffixIcon: Obx(() => CombinationButton(
                          text:
                              'delivery_order_label_check_detail_confirm_submit'
                                  .tr,
                          isEnabled: state.canSubmitLabelBinding.value,
                          click: () => askDialog(
                            content:
                                'delivery_order_label_check_detail_confirm_checked_tips'
                                    .tr,
                            confirm: () => _submit(),
                          ),
                        )),
                  ),
                ),
              ),
            ],
          ),
          Container(
            margin: const EdgeInsets.only(left: 10, right: 10),
            child: Row(
              children: [
                ExpandedFrameText(
                  text: 'delivery_order_label_check_detail_material'.tr,
                  isBold: true,
                  textColor: Colors.white,
                  borderColor: Colors.black,
                  backgroundColor: Colors.blue,
                ),
                SizedBox(
                  width: 100,
                  child: FrameText(
                    text: 'delivery_order_label_check_detail_quantity'.tr,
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
      _DeliveryOrderBindingLabelDetailItem(item: item);
}

/// 标签明细项（单条标签信息展示）
///
/// 使用说明：[item] 为标签字段字符串列表，按固定顺序渲染。
class _DeliveryOrderBindingLabelDetailItem extends StatelessWidget {
  final List<String> item;

  const _DeliveryOrderBindingLabelDetailItem({required this.item});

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
