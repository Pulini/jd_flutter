import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/picking_bar_code_info.dart';
import 'package:jd_flutter/fun/other/maintain_label/maintain_label_logic.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';

/// 维修单-创建组合标签页：勾选多张领料条码组合成一张标签
///
/// 使用说明：作为独立路由打开，复用 `MaintainLabelLogic`；确认后进入标签预览打印。
class MaintainLabelCreateMixPage extends StatefulWidget {
  const MaintainLabelCreateMixPage({super.key});

  @override
  State<MaintainLabelCreateMixPage> createState() =>
      _MaintainLabelCreateMixPageState();
}

class _MaintainLabelCreateMixPageState
    extends State<MaintainLabelCreateMixPage> {
  final logic = Get.find<MaintainLabelLogic>();
  final state = Get.find<MaintainLabelLogic>().state;
  var maxLabelNumController = TextEditingController();

  Widget _item(List<PickingBarCodeInfo> data) =>
      _MaintainLabelCreateMixItem(data: data, logic: logic);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ever(state.maxLabel, (v) => maxLabelNumController.text = v.toString());
    });
  }

  @override
  void dispose() {
    maxLabelNumController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: "创建混码标签",
      body: Column(
        children: [
          Container(
            height: 40,
            padding: const EdgeInsets.only(left: 10, right: 10),
            child: TextField(
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              controller: maxLabelNumController,
              decoration: InputDecoration(
                labelText: 'other_maintain_label_max_label_num'.tr,
                contentPadding: const EdgeInsets.only(left: 15),
                filled: true,
                fillColor: Colors.grey.shade200,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(50),
                  borderSide: const BorderSide(color: Colors.transparent),
                ),
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(50)),
                ),
                hintStyle: const TextStyle(color: Colors.white),
                prefixIcon: IconButton(
                  onPressed: () => maxLabelNumController.clear(),
                  icon:
                      const Icon(Icons.replay_circle_filled, color: Colors.red),
                ),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Obx(() => CombinationButton(
                          combination: Combination.left,
                          isEnabled: state.createMixLabelsData.any(
                            (v) => v.any((v2) => v2.isSelected.value),
                          ),
                          text: 'other_maintain_label_fill_remaining'.tr,
                          click: () => logic.fillRemainingQty(),
                        )),
                    Obx(() => CombinationButton(
                          combination: Combination.right,
                          isEnabled: state.createMixLabelsData.any(
                            (v) => v.any((v2) =>
                                v2.isSelected.value && v2.packingQty.value > 0),
                          ),
                          text: 'other_maintain_label_create'.tr,
                          click: () => logic.createMixLabel(
                              maxLabelNumController.text.toIntTry()),
                        )),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Obx(() => ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: state.createMixLabelsData.length,
                  itemBuilder: (c, i) => _item(state.createMixLabelsData[i]),
                )),
          )
        ],
      ),
    );
  }
}

/// 组合标签可选条码项
///
/// 使用说明：[data] 为领料条码集合，[logic] 用于勾选联动。
class _MaintainLabelCreateMixItem extends StatelessWidget {
  final List<PickingBarCodeInfo> data;
  final MaintainLabelLogic logic;

  const _MaintainLabelCreateMixItem({
    required this.data,
    required this.logic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey, width: 2),
        gradient:  LinearGradient(
          colors: [Colors.blue.shade50, Colors.white],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textSpan(
            hint: 'other_maintain_label_size_colon'.tr,
            text: data.first.size ?? '',
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ExpandedFrameText(
                lineHeight: 40,
                text: 'other_maintain_label_instruction'.tr,
                alignment: Alignment.center,
                isBold: true,
                flex: 3,
                backgroundColor: Colors.blue.shade100,
                borderColor: Colors.black,
              ),
              ExpandedFrameText(
                lineHeight: 40,
                text: 'other_maintain_label_remaining_num'.tr,
                alignment: Alignment.center,
                isBold: true,
                flex: 1,
                backgroundColor: Colors.blue.shade100,
                borderColor: Colors.black,
              ),
              ExpandedFrameText(
                lineHeight: 40,
                text: 'other_maintain_label_box_num'.tr,
                alignment: Alignment.center,
                isBold: true,
                flex: 2,
                backgroundColor: Colors.blue.shade100,
                borderColor: Colors.black,
              ),
              SizedBox(
                height: 35,
                child: Obx(() => Checkbox(
                      value: data.every((v) => v.isSelected.value),
                      onChanged: (v) {
                        for (var sub in data) {
                          sub.isSelected.value = v!;
                        }
                        logic.refreshMaxLabel();
                      },
                    )),
              ),
            ],
          ),
          for (var sub in data)
            Row(
              children: [
                ExpandedFrameText(
                  lineHeight: 40,
                  text: sub.mtono ?? '',
                  flex: 3,
                  backgroundColor: Colors.white,
                  borderColor: Colors.black,
                ),
                ExpandedFrameText(
                  lineHeight: 40,
                  text: sub.surplusQty.toShowString(),
                  alignment: Alignment.center,
                  flex: 1,
                  backgroundColor: Colors.white,
                  borderColor: Colors.black,
                ),
                Expanded(
                    flex: 2,
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.only(
                        left: 3,
                        right: 3,
                        bottom: 3,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black),
                      ),
                      child: TextField(
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        controller: sub.packingQtyController,
                        decoration: const InputDecoration(
                          contentPadding:
                              EdgeInsets.only(top: 0, bottom: 15),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        onChanged: (v) {
                          sub.packingQty.value = v.toDoubleTry();
                          logic.refreshMaxLabel();
                        },
                      ),
                    )),
                SizedBox(
                  height: 40,
                  child: Obx(() => Checkbox(
                        value: sub.isSelected.value,
                        onChanged: (v) {
                          sub.isSelected.value = v!;
                          logic.refreshMaxLabel();
                        },
                      )),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
