import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/show_color_batch.dart';
import 'package:jd_flutter/bean/http/response/stuff_quality_inspection_info.dart';
import 'package:jd_flutter/bean/http/response/visit_photo_bean.dart';
import 'package:jd_flutter/fun/warehouse/in/stuff_quality_inspection/stuff_quality_inspection_dialog.dart';
import 'package:jd_flutter/fun/warehouse/in/stuff_quality_inspection/stuff_quality_inspection_logic.dart';
import 'package:jd_flutter/fun/warehouse/in/stuff_quality_inspection/stuff_quality_inspection_state.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/check_box_widget.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/spinner_widget.dart';

/// 来料品质检验页：录入检验结果（合格/不合格/短装等）并提交
///
/// 使用说明：作为独立路由打开；提交后可跳转不合格标签页。
class StuffQualityInspectionPage extends StatefulWidget {
  const StuffQualityInspectionPage({super.key});

  @override
  State<StuffQualityInspectionPage> createState() =>
      _StuffQualityInspectionPageState();
}

class _StuffQualityInspectionPageState
    extends State<StuffQualityInspectionPage> {
  final StuffQualityInspectionLogic logic =
      Get.put(StuffQualityInspectionLogic());
  final StuffQualityInspectionState state =
      Get.find<StuffQualityInspectionLogic>().state;

  late SpinnerController spinnerController1;
  late SpinnerController spinnerController2;
  late SpinnerController spinnerController3;

  Container _text({required String mes}) {
    return Container(
      height: 35,
      decoration: BoxDecoration(
        color: Colors.white, // 背景颜色
        border: Border.all(
          color: Colors.grey, // 边框颜色
          width: 1.0, // 边框宽度
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 5, bottom: 5),
        child: Center(
          child: Text(
            mes,
            style: const TextStyle(color: Colors.black),
          ),
        ),
      ),
    );
  }

  GestureDetector _colorItem(ShowColorBatch data, int position) {
    return GestureDetector(
      onLongPress: () {
        logic.removeColor(position);
      },
      child: Row(
        children: [
          Expanded(
              child: _text(
            mes: data.batch ?? '',
          )),
          Expanded(
              child: _text(
            mes: data.qty ?? '',
          ))
        ],
      ),
    );
  }

  void showColor(String qty) {
    if (state.inspectionColorList.isNotEmpty) {
      state.unColorQty.value = qty
          .toDoubleTry()
          .sub(state.inspectionColorList
              .map((v2) => v2.qty.toDoubleTry())
              .reduce((a, b) => a.add(b)))
          .toStringAsFixed(3);
    } else {
      state.unColorQty.value = qty;
    }
    var colorController = TextEditingController(); //色系
    var qtyController = TextEditingController(); //数量
    qtyController.text = state.unColorQty.value;
    Get.dialog(
      PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text('quality_inspection_color_message'.tr),
          content: SizedBox(
            width: 400,
            height: 280,
            child: Column(
              children: [
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                        child: Center(
                      child: textSpan(
                          hint: 'stuff_quality_inspection_stock_in_qty'.tr,
                          text: qty),
                    )),
                    Expanded(
                        child: Center(
                      child: Obx(() => textSpan(
                          hint: 'stuff_quality_inspection_uncolored_qty'.tr,
                          text: state.unColorQty.value)),
                    ))
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                        child: EditText(
                      hint: 'stuff_quality_inspection_color'.tr,
                      controller: colorController,
                    )),
                    Expanded(
                        child: NumberDecimalEditText(
                      hint: 'stuff_quality_inspection_quantity'.tr,
                      controller: qtyController,
                      onChanged: (qty) {
                        if (qty > state.unColorQty.value.toDoubleTry()) {
                          qtyController.text = state.unColorQty.value;
                        }
                      },
                    ))
                  ],
                ),
                SizedBox(
                  width: 120,
                  child: CombinationButton(
                    //分色
                    text: 'stuff_quality_inspection_add'.tr,
                    click: () {
                      logic.addColor(colorController.text, qtyController.text);
                      qtyController.text = state.unColorQty.value;
                    },
                    combination: Combination.intact,
                  ),
                ),
                Expanded(
                  child: Obx(() => ListView.builder(
                        itemCount: state.inspectionColorList.length,
                        itemBuilder: (c, i) =>
                            _colorItem(state.inspectionColorList[i], i),
                      )),
                )
              ],
            ),
          ),
          contentPadding: const EdgeInsets.only(left: 10, right: 10),
          actionsPadding: const EdgeInsets.only(right: 10, bottom: 10),
          actions: [
            TextButton(
              onPressed: () {
                if (state.unColorQty.value.toDoubleTry() > 0) {
                  showSnackBar(message: 'quality_inspection_have_no_color'.tr);
                } else {
                  Get.back();
                }
              },
              child: Text('dialog_default_confirm'.tr),
            ),
            TextButton(
              onPressed: () => Get.back(),
              child: Text(
                'dialog_default_cancel'.tr,
                style: const TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Container _leavePhotoItem(VisitPhotoBean data, int index) {
    return Container(
        margin: const EdgeInsets.only(left: 20),
        child: GestureDetector(
          onTap: () {
            if (data.typeAdd == "0") {
              takePhoto(callback: (f) {
                logic.addPicture(f.toBase64());
              });
            }
          },
          onLongPress: () {
            logic.removePicture(index);
          },
          child: data.typeAdd != '0'
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: Image.memory(
                    base64Decode(data.photo!),
                    gaplessPlayback: true,
                    width: 120,
                    height: 80,
                    fit: BoxFit.cover,
                  ),
                )
              : const Icon(
                  Icons.add_a_photo_outlined,
                  color: Colors.blueAccent,
                  size: 50,
                ),
        ));
  }

  Container spText({required String name, required String text}) => Container(
        height: 40,
        margin: const EdgeInsets.all(5),
        padding: const EdgeInsets.only(left: 10, right: 10),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            color: Colors.grey.shade300),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              name,
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(text,
                style: const TextStyle(color: Colors.black, fontSize: 16))
          ],
        ),
      );

  List<Widget> getBody() {
    var tips = expandedTextSpan(
      flex: 2,
      hint: 'stuff_quality_inspection_select_diff_material_tips'.tr,
      text: '',
      hintColor: Colors.red,
      fontSize: 16,
    );
    var people = Obx(() => textSpan(
          hint: 'stuff_quality_inspection_default_approver'.tr,
          text:
              '${state.peoPleInfo.value.liableEmpName ?? ''}(${state.peoPleInfo.value.liableEmpCode ?? ''})',
        ));

    var inspectionType = Obx(() => state.inspectionTypeEnable.value
        ? Spinner(controller: spinnerController1)
        : spText(
            name: 'quality_inspection_method'.tr,
            text: state.inspectionType.value,
          ));
    var type = Obx(() => state.typeEnable.value
        ? Spinner(controller: spinnerController2)
        : spText(
            name: 'quality_inspection_category'.tr,
            text: state.type.value,
          ));
    var groupType = Obx(() => state.groupTypeEnable.value
        ? Spinner(controller: spinnerController3)
        : spText(
            name: 'quality_inspection_accepting_unit'.tr,
            text: state.groupType.value,
          ));
    var defectRepairQty = Obx(() => NumberDecimalEditText(
          max: state.defectRepairQtyMax.value,
          hint: 'quality_inspection_defect_repair_count'.tr,
          controller: logic.defectRepairCountController,
          onChanged: (d) => logic.inputDefectRepairQty(d),
        ));
    var inspectionQuantity = Obx(() => NumberDecimalEditText(
          hint: 'quality_inspection_inspection_quantity'.tr,
          controller: logic.inspectionQuantityController,
          inputEnable: state.inspectionEnable.value,
        ));
    var waitInspectionQuantity = Obx(() => NumberDecimalEditText(
          hint: 'quality_inspection_sampling_quantity'.tr,
          controller: logic.waitInspectionQuantityController,
          inputEnable: state.waitInputInspectionEnable.value,
        ));
    var qualifiedQuantity = NumberDecimalEditText(
      hint: 'quality_inspection_qualified_quantity'.tr,
      controller: logic.qualifiedController,
      inputEnable: false,
    );

    var unqualifiedQuantity = Obx(() => NumberDecimalEditText(
          hint: 'quality_inspection_unqualified_quantity'.tr,
          controller: logic.unqualifiedQualifiedController,
          inputEnable: state.unqualifiedQuantityEnable.value,
          onChanged: (d) => logic.inputUnqualified(d),
        ));

    var shortQuantity = Obx(() => NumberDecimalEditText(
          hint: 'quality_inspection_short_quantity'.tr,
          controller: logic.shortQualifiedController,
          inputEnable: state.shortQuantityEnable.value,
          onChanged: (d) => logic.inputShort(d),
        ));
    var reviewer = NumberEditText(
      hint: 'quality_inspection_reviewer'.tr,
      controller: logic.reviewerController,
    );
    var ngType = Obx(() => EditText(
          readOnly: true,
          isEnable: state.unqualifiedQuantity.value > 0 ||
              state.shortQualifiedQty.value > 0 ||
              state.defectRepairQty.value > 0,
          hint: 'quality_inspection_ng_type'.tr,
          controller: logic.ngController,
          myIcon: const Icon(Icons.search),
          onIconTap: () => logic.getNgType(),
        ));
    var exceptionDescription = Obx(() => EditText(
          isEnable: state.abnormalExplanationEnable.value,
          hint: 'quality_inspection_exception_description'.tr,
          controller: logic.exceptionDescriptionController,
        ));

    var processingMethod = state.processingMethodEnable.value
        ? EditText(
            hint: 'quality_inspection_processing_method'.tr,
            controller: logic.processingMethodController,
            myIcon: const Icon(Icons.search),
            onIconTap: () => logic.getHandleType(),
          )
        : spText(
            name: 'quality_inspection_processing_method'.tr,
            text: state.noType.value,
          );

    var availability = NumberDecimalEditText(
      hint: 'quality_inspection_availability'.tr,
      controller: logic.availabilityController,
      onChanged: (d) {
        if (d < 0) {
          logic.availabilityController.text = '0';
        }
        // logic.countDefectRepair(d);
      },
      max: 100,
    );
    var photo = Text(
      'quality_inspection_photo'.tr,
      style: const TextStyle(
        color: Colors.red,
        fontSize: 14,
        fontWeight: FontWeight.bold,
      ),
    );
    var photoListView = Obx(() => Container(
          height: 140,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(4.0)),
            border: Border.all(width: 1, color: Colors.blue),
          ),
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            scrollDirection: Axis.horizontal,
            itemCount: state.picture.length,
            itemBuilder: (BuildContext context, int index) =>
                _leavePhotoItem(state.picture.toList()[index], index),
          ),
        ));

    submitInspection({List<InstructionInfo>? list}) {
      logic.submitInspection(
        spinnerController1.select.value,
        spinnerController2.select.value,
        spinnerController3.select.value,
        instructionList: list,
        success: (mes) => successDialog(
          content: mes,
          back: () => Get.back(result: true),
        ),
      );
    }

    var submit = CombinationButton(
      text: 'quality_inspection_submit'.tr,
      click: () => askDialog(
        content: 'quality_inspection_sure_submit'.tr,
        confirm: () => logic.hasDefect()
            ? selectInstruction(
                unqualifiedQty:
                    logic.unqualifiedQualifiedController.text.toDoubleTry(),
                shortQty: logic.shortQualifiedController.text.toDoubleTry(),
                params: state.ordersMap,
                next: (list) => submitInspection(list: list),
                cancel: () => submitInspection(),
              )
            : submitInspection(),
      ),
      combination: Combination.intact,
    );
    return isPad()
        ? <Widget>[
            Row(
              children: [
                if (state.isShowTips.value) tips,
                people,
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: inspectionType),
                const SizedBox(width: 20),
                Expanded(child: type),
                const SizedBox(width: 20),
                Expanded(child: groupType),
                const SizedBox(width: 20),
                Expanded(child: defectRepairQty),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: inspectionQuantity),
                Expanded(child: waitInspectionQuantity),
                Expanded(child: qualifiedQuantity),
                Expanded(child: unqualifiedQuantity),
                Expanded(child: shortQuantity),
                Expanded(child: reviewer)
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: ngType),
                Expanded(child: exceptionDescription),
                Expanded(child: processingMethod),
                Expanded(child: availability)
              ],
            ),
            const SizedBox(height: 10),
            photo,
            const SizedBox(height: 20),
            photoListView,
            const SizedBox(height: 80),
            SizedBox(width: double.infinity, child: submit)
          ]
        : <Widget>[
            if (state.isShowTips.value) tips,
            people,
            Row(
              children: [
                Expanded(child: inspectionType),
                Expanded(flex: 2, child: type),
              ],
            ),
            Row(
              children: [
                Expanded(child: groupType),
                Expanded(child: defectRepairQty),
              ],
            ),
            Row(
              children: [
                Expanded(child: inspectionQuantity),
                Expanded(child: waitInspectionQuantity),
              ],
            ),
            Row(
              children: [
                Expanded(child: qualifiedQuantity),
                Expanded(child: unqualifiedQuantity),
              ],
            ),
            Row(
              children: [
                Expanded(child: shortQuantity),
                Expanded(child: reviewer)
              ],
            ),
            Row(
              children: [
                Expanded(child: ngType),
                Expanded(child: exceptionDescription),
              ],
            ),
            Row(
              children: [
                Expanded(child: processingMethod),
                Expanded(child: availability)
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 10),
              child: photo,
            ),
            photoListView,
            const SizedBox(height: 80),
            SizedBox(width: double.infinity, child: submit)
          ];
  }

  @override
  Widget build(BuildContext context) {
    var compromise = Obx(() => CheckBox(
          onChanged: (s) {
            //是否让步
            state.compromise.value = !state.compromise.value;
          },
          name: 'quality_inspection_compromise'.tr,
          value: state.compromise.value,
        ));
    var color = Obx(() => Visibility(
          visible: state.showColor.value,
          child: CombinationButton(
            //分色
            text: 'quality_inspection_color'.tr,
            click: () => showColor(logic.qualifiedController.text),
            combination: Combination.intact,
          ),
        ));
    var allBtn = Obx(() => Visibility(
          visible: state.showAllBtn.value,
          child: CombinationButton(
            text: state.showAllBtnName.value,
            click: () => logic.allBtn(),
            combination: Combination.intact,
          ),
        ));
    return pageBody(
      title: 'quality_inspection_title'.tr,
      actions: [
        compromise,
        if (isPad()) ...[
          const SizedBox(width: 10),
          color,
          const SizedBox(width: 10),
          allBtn
        ]
      ],
      body: Padding(
        padding: const EdgeInsets.only(left: 10, right: 10),
        child: SingleChildScrollView(
          child: Column(children: [
            if (!isPad())
              Row(
                children: [
                  Expanded(child: color),
                  Expanded(child: allBtn),
                ],
              ),
            ...getBody()
          ]),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    if (Get.arguments != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        state.fromInspectionType = Get.arguments['inspectionType'];
        if (Get.arguments['inspectionType'] == '1') {
          logic.getData(Get.arguments['dataList']);
        } else {
          logic.getTemporary(Get.arguments['temporaryDetail']);
        }
      });
    }
    spinnerController1 = SpinnerController(dataList: state.list1);
    spinnerController2 = SpinnerController(dataList: state.list2);
    spinnerController3 = SpinnerController(dataList: state.list3);

    state.picture.clear();
    state.picture.add(VisitPhotoBean(photo: "", typeAdd: "0"));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      logic.searchPeople(userInfo?.number ?? '');
    });
  }

  @override
  void dispose() {
    Get.delete<StuffQualityInspectionLogic>();
    super.dispose();
  }
}
