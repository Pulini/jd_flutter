import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_carton_label_binding_info.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/preview_label_list_widget.dart';
import 'package:jd_flutter/widget/preview_label_widget.dart';
import 'package:jd_flutter/widget/preview_web_label_widget.dart';
import 'package:jd_flutter/widget/tsc_label_templates/dynamic_label_110w.dart';

import 'sap_carton_label_binding_state.dart';

class SapCartonLabelBindingLogic extends GetxController {
  final SapCartonLabelBindingState state = SapCartonLabelBindingState();

  @override
  onReady() {
    getOperationType();
    super.onReady();
  }

  void getOperationType() {
    ever(state.labelList, (v) {
      var list = _getBoxLabelListAndLabelList();
      List<List<SapLabelBindingInfo>> boxLabelList = list[0];
      List<SapLabelBindingInfo> labelList = list[1];
      //无大标 有小标 = 小标绑定到系统生成的大标
      //单个大标 无小标 = 大标解绑
      //单个大标 有小标 = 小标绑定到大标
      //多个大标 无小标 = 前面扫大标转移到最后一个大标
      //多个大标 有小标 = 前面扫大标和小标转移到最后一个大标

      //无大标并且无小标 = 初始状态
      if (boxLabelList.isEmpty && labelList.isEmpty) {
        state.operationType = ScanLabelOperationType.unKnown;
        state.operationTypeText.value =
            getOperationTypeText(ScanLabelOperationType.unKnown);
      }

      //无大标 有小标 = 小标绑定到系统生成的大标
      if (boxLabelList.isEmpty && labelList.isNotEmpty) {
        state.operationType = ScanLabelOperationType.create;
        state.operationTypeText.value =
            getOperationTypeText(ScanLabelOperationType.create);
      }

      //单个大标 无小标 = 大标解绑
      if (boxLabelList.length == 1 && labelList.isEmpty) {
        state.operationType = ScanLabelOperationType.unbind;
        state.operationTypeText.value =
            getOperationTypeText(ScanLabelOperationType.unbind);
      }

      //单个大标 有小标 = 小标绑定到大标
      if (boxLabelList.length == 1 && labelList.isNotEmpty) {
        state.operationType = ScanLabelOperationType.binding;
        state.operationTypeText.value =
            getOperationTypeText(ScanLabelOperationType.binding);
      }

      //多个大标 无小标 = 前面扫大标转移到最后一个大标
      //多个大标 有小标 = 前面扫大标和小标转移到最后一个大标
      if (boxLabelList.length > 1) {
        state.operationType = ScanLabelOperationType.transfer;
        state.operationTypeText.value =
            getOperationTypeText(ScanLabelOperationType.transfer);
      }
    });
  }

  void scanLabel(String code) {
    if (state.labelList.any((v) => v.labelID == code || v.boxLabelID == code)) {
      errorDialog(content: 'carton_label_binding_label_exists'.tr);
    } else {
      state.getLabelInfo(
        labelCode: code,
        success: (list) {
          if (state.labelList.isNotEmpty &&
              state.labelList[0].labelType() != list[0].labelType()) {
            errorDialog(content: 'carton_label_binding_error_tips'.tr);
          } else {
            for (var label in list) {
              if (!state.labelList.any((v) => v.labelID == label.labelID)) {
                state.labelList.add(label);
              }
            }
          }
        },
        error: (msg) => errorDialog(content: msg),
      );
    }
  }

  List _getBoxLabelListAndLabelList() {
    List<List<SapLabelBindingInfo>> boxLabelList = [];
    List<SapLabelBindingInfo> labelList = [];
    var list =
        groupBy(state.labelList, (v) => v.isBoxLabel ? v.labelID : v.boxLabelID)
            .values
            .toList();
    for (var item in list) {
      if (item.any((v) => v.isBoxLabel)) {
        boxLabelList.add(item);
      } else {
        labelList.addAll(item);
      }
    }
    return [boxLabelList, labelList];
  }

  List<List<SapLabelBindingInfo>> getLabelList() {
    var list = _getBoxLabelListAndLabelList();
    List<List<SapLabelBindingInfo>> boxLabelList = list[0];
    List<SapLabelBindingInfo> labelList = list[1];
    return [
      if (labelList.isNotEmpty) labelList,
      if (boxLabelList.isNotEmpty) ...boxLabelList
    ];
  }

  void deleteLabel(SapLabelBindingInfo sub) {
    state.labelList.remove(sub);
  }

  SapLabelBindingInfo? getTargetBoxLabel() {
    if (state.operationType == ScanLabelOperationType.create) {
      return null;
    } else {
      return (_getBoxLabelListAndLabelList()[0]
              as List<List<SapLabelBindingInfo>>)
          .last
          .firstWhere((v) => v.isBoxLabel);
    }
  }

  void operationSubmit({
    required double long,
    required double width,
    required double height,
    required double outWeight,
  }) {
    var list = _getBoxLabelListAndLabelList();
    List<List<SapLabelBindingInfo>> boxLabelList = list[0];
    List<SapLabelBindingInfo> labelList = list[1];
    SapLabelBindingInfo? targetBoxLabel;
    if (state.operationType != ScanLabelOperationType.create) {
      targetBoxLabel = boxLabelList.last.firstWhere((v) => v.isBoxLabel);
      for (var i = 0; i < boxLabelList.length - 1; ++i) {
        labelList.addAll(boxLabelList[i]);
      }
    }

    targetBoxLabel == null
        ? labelList[0].supplierNumber ?? ''
        : targetBoxLabel.supplierNumber ?? '';

    var supplierNumber =
        groupBy(labelList, (v) => v.supplierNumber ?? '').length > 1
            ? ''
            : labelList[0].supplierNumber ?? '';
    state.operationSubmit(
      long: long,
      width: width,
      height: height,
      outWeight: outWeight,
      targetBoxLabelID: targetBoxLabel?.labelID ?? '',
      factoryNo: targetBoxLabel == null
          ? labelList[0].factoryNo ?? ''
          : targetBoxLabel.factoryNo ?? '',
      supplierNumber: supplierNumber,
      labelList: labelList,
      success: (msg) => successDialog(
        content: msg,
        back: () => askDialog(
          content: 'carton_label_binding_print_out_box_label_tips'.tr,
          confirm: () => printNewBoxLabel(),
        ),
      ),
      error: (msg) => errorDialog(content: msg),
    );
  }

  void printNewBoxLabel() {
    state.getLabelPrintInfo(
      success: (labelsData) {
        askDialog(
          title: 'carton_label_binding_print_label'.tr,
          content: 'carton_label_binding_select_label_type'.tr,
          confirmText: 'carton_label_binding_material_label'.tr,
          confirmColor: Colors.blue,
          // confirm: () => toPrintView(createOutBoxLabel(labelsData, true)),
          confirm: () => toWebPrint(labelsData, 1),
          cancelText: 'carton_label_binding_common_label'.tr,
          cancelColor: Colors.blue,
          // cancel: () => toPrintView(createOutBoxLabel(labelsData, false)),
          cancel: () => toWebPrint(labelsData, 0),
        );
      },
      error: (msg) => errorDialog(content: msg),
    );
  }

  void toWebPrint(
    Map<SapPrintLabelInfo, List<SapPrintLabelSubInfo>> labelsData,
    int hasMaterialList,
  ) {
    var labels = <Map<String, dynamic>>[];
    labelsData.forEach((k, v) {
      labels.add({
        'BQID': k.labelID ?? '',
        'ZBQLX': k.labelType ?? '',
      });
    });
    Get.to(() => PreviewWebLabelList(
          labelCodes: labels,
          hasMaterialList: hasMaterialList,
        ));
  }

  void toPrintView(List<Widget> labelView) {
    Get.to(() => labelView.length > 1
        ? PreviewLabelList(labelWidgets: labelView, isDynamic: true)
        : PreviewLabel(labelWidget: labelView[0], isDynamic: true));
  }

  List<Widget> createOutBoxLabel(
    Map<SapPrintLabelInfo, List<SapPrintLabelSubInfo>> labelList,
    bool hasMaterialList,
  ) {
    var labelView = <Widget>[];
    labelList.forEach((label, materials) {
      var materialList = <List>[];
      if (hasMaterialList) {
        groupBy(materials, (v) => v.generalMaterialNumber).forEach((k, v) {
          materialList.add([
            k,
            v[0].materialDescription.allowWordTruncation(),
            v
                .map((v2) => v2.inBoxQty ?? 0)
                .reduce((a, b) => a.add(b))
                .toShowString(),
            v[0].unit,
          ]);
        });
      }
      labelView.add(dynamicOutBoxLabel1095n1096(
        productName: label.materialDeclarationName ?? '',
        companyOrderType: '${label.factoryNo}${label.supplementType}',
        customsDeclarationType: label.customsDeclarationType ?? '',
        materialList: materialList,
        pieceNo: label.pieceNo ?? '',
        grossWeight: label.grossWeight.toShowString(),
        netWeight: label.netWeight.toShowString(),
        qrCode: label.labelID ?? '',
        pieceID: label.pieceID ?? '',
        specifications: label.getLongWidthHeight(),
        volume: label.volume.toShowString(),
        supplier: label.supplierNumber ?? '',
        manufactureDate: label.manufactureDate ?? '',
        consignee: label.shipToParty ?? '',
        hasNotes: true,
        notes: label.remarks ?? '',
      ));
    });
    return labelView;
  }
}
