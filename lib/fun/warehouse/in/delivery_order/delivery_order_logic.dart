import 'package:collection/collection.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/delivery_order_info.dart';
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/fun/warehouse/in/delivery_order/delivery_order_binding_label_detail_view.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';

import 'delivery_order_label_binding_view.dart';
import 'delivery_order_state.dart';

class DeliveryOrderLogic extends GetxController {
  final DeliveryOrderState state = DeliveryOrderState();

  void queryDeliveryOrders({
    required String startDate,
    required String endDate,
    required String typeBody,
    required String instruction,
    required String supplier,
    required String purchaseOrder,
    required String materialCode,
    required String company,
    required String workerNumber,
    required String workCenter,
    required String warehouse,
    required String factory,
    required String division,
  }) {
    state.getDeliveryOrders(
      startDate: startDate,
      endDate: endDate,
      typeBody: typeBody,
      instruction: instruction,
      supplier: supplier,
      purchaseOrder: purchaseOrder,
      materialCode: materialCode,
      company: company,
      workerNumber: workerNumber.ifEmpty(userInfo?.number ?? ''),
      workCenter: workCenter,
      warehouse: warehouse,
      factory: factory,
      division: division,
      success: (msg) {},
      error: (msg) => errorDialog(content: msg),
    );
  }

  void getOrderDetail({
    required bool isExempt,
    required bool isCheckOrder,
    required String factoryNumber,
    required String deliNo,
    required String workCenterID,
    required Function() goTo,
  }) {
    error(String msg) => errorDialog(content: msg);
    state.factoryNumber = factoryNumber;
    if (isCheckOrder) {
      if (isExempt) {
        state.getDeliveryOrdersDetails(
          deliNo: deliNo,
          line: workCenterID,
          success: goTo,
          error: error,
        );
      } else {
        state.getTemporaryDetail(
          zno: deliNo,
          success: () => state.getDeliveryOrdersDetails(
            deliNo: deliNo,
            line: workCenterID,
            success: goTo,
            error: error,
          ),
          error: error,
        );
      }
    } else {
      state.getDeliveryOrdersDetails(
        deliNo: deliNo,
        line: workCenterID,
        success: goTo,
        error: error,
      );
    }
  }

  void checkWorkerNumber(String number) {
    if (number.trim().length >= 6) {
      getWorkerInfo(
        number: number,
        workers: (list) {
          state.inspectorName.value = list[0].empName ?? '';
          state.inspectorNumber.value = number;
          spSave(
              '$spSaveDeliveryOrderCheckInspectorNumber${state.detailInfo.division}',
              number);
        },
        error: (msg) {
          state.inspectorName.value = '';
          state.inspectorNumber.value = '';
        },
      );
    } else {
      state.inspectorName.value = '';
      state.inspectorNumber.value = '';
    }
  }

  void cleanCheck() {
    state.locationList.value = [];
    state.locationName.value = '';
    state.locationId.value = '';
    state.inspectorName.value = '';
    state.inspectorNumber.value = '';
    state.factoryNumber = '';
  }

  void saveCheck() {
    state.saveCheck(
      success: (msg) =>
          successDialog(content: msg, back: () => Get.back(result: true)),
      error: (msg) => errorDialog(content: msg),
    );
  }

  int getPickerInitIndex() {
    var index = state.locationList
        .indexWhere((v) => v.storageLocationNumber == state.locationId.value);
    return index == -1 ? 0 : index;
  }

  void pickLocation(int index) {
    state.locationId.value =
        state.locationList[index].storageLocationNumber ?? '';
    state.locationName.value = state.locationList[index].name ?? '';
    spSave(spSaveDeliveryOrderCheckLocation, state.locationId.value);
  }

  List<DeliveryOrderInfo> getSelectedList() => [
        for (var v in state.deliveryOrderList)
          for (var v2 in v)
            if (v2.isSelected.value) v2
      ];

  void checkReversalStockIn({
    required Function(List<ReversalLabelInfo>) reversalWithCode,
    required Function() reversal,
  }) {
    var exempt = 0;
    var notExempt = 0;
    var submitList = <DeliveryOrderInfo>[];
    for (var v in state.deliveryOrderList) {
      for (var v2 in v) {
        if (v2.isSelected.value) {
          submitList.add(v2);
          if (v2.isExempt == true) {
            exempt++;
          } else {
            notExempt++;
          }
        }
      }
    }
    if (exempt > 0 && notExempt > 0) {
      errorDialog(
          content: 'delivery_order_selected_contains_exempt_and_not_exempt'.tr);
      return;
    }
    var orderNoList = <DeliveryOrderInfo>[];
    for (var v in getSelectedList()) {
      if (!orderNoList.any((v2) => v2.deliNo == v.deliNo)) orderNoList.add(v);
    }
    state.checkReversalStockIn(
      reversalList: orderNoList,
      reversalWithCode: reversalWithCode,
      reversal: reversal,
    );
  }

  void reversalStockIn({
    required String workCenterID,
    required String reason,
    List<ReversalLabelInfo>? labels,
    required Function() refresh,
  }) {
    var orderNoList = <DeliveryOrderInfo>[];
    for (var v in getSelectedList()) {
      if (!orderNoList.any((v2) => v2.deliNo == v.deliNo)) orderNoList.add(v);
    }
    state.reversalStockIn(
      workCenterID: workCenterID,
      reason: reason,
      reversalList: orderNoList,
      label: [
        for (var v in (labels ?? <ReversalLabelInfo>[])) v.pieceNo ?? '',
      ],
      success: (msg) => successDialog(content: msg, back: refresh),
      error: (msg) => errorDialog(content: msg),
    );
  }

  void checkReversalStockOut({
    required Function() reversal,
  }) {
    var notPackingMaterials = 0;
    var exempt = 0;
    var notExempt = 0;
    var submitList = <DeliveryOrderInfo>[];
    for (var v in state.deliveryOrderList) {
      for (var v2 in v) {
        if (v2.isSelected.value) {
          submitList.add(v2);
          if (v2.isPackingMaterials == false) {
            notPackingMaterials++;
          }
          if (v2.isExempt == true) {
            exempt++;
          } else {
            notExempt++;
          }
        }
      }
    }
    if (notPackingMaterials > 0) {
      errorDialog(content: 'delivery_order_selected_contains_not_in_and_in'.tr);
      return;
    }
    if (exempt > 0 && notExempt > 0) {
      errorDialog(
          content: 'delivery_order_selected_contains_exempt_and_not_exempt'.tr);
      return;
    }
    reversal.call();
  }

  void reversalStockOut({
    required String workCenterID,
    required String reason,
    required Function() refresh,
  }) {
    var orderNoList = <DeliveryOrderInfo>[];
    for (var v in getSelectedList()) {
      if (!orderNoList.any((v2) => v2.deliNo == v.deliNo)) orderNoList.add(v);
    }
    state.reversalStockOut(
      workCenterID: workCenterID,
      reason: reason,
      reversalList: orderNoList,
      success: (msg) => successDialog(content: msg, back: refresh),
      error: (msg) => errorDialog(content: msg),
    );
  }

  void _initLabelList(List<DeliveryOrderLabelInfo> list) {
    state.materialList.forEach((k, v) {
      for (var label in list) {
        if (label.materialCode == k || label.isOutBoxLabel()) {
          if (!state.orderLabelList
              .any((v2) => v2.labelId() == label.labelId())) {
            state.orderLabelList.add(label);
          }
        }
      }
    });
    state.scannedLabelList.value = state.orderLabelList
        .where((v) => v.isBind && !v.isOutBoxLabel())
        .toList();
  }

  void getSupplierLabelInfo({
    required List<DeliveryOrderInfo> group,
    required Function(bool) refresh,
  }) {
    state.materialList.clear();
    groupBy(group, (v) => v.materialCode ?? '').forEach((k, v) {
      var sizeList = <String, double>{};
      for (var v2 in v) {
        for (DeliveryOrderSizeInfo v3 in (v2.deliSize ?? [])) {
          if (sizeList.keys.contains(v3.size ?? '')) {
            sizeList[v3.size ?? ''] =
                sizeList[v3.size ?? ''].add(v3.qty.toDoubleTry());
          } else {
            sizeList[v3.size ?? ''] = v3.qty.toDoubleTry();
          }
        }
      }
      state.materialList[k] = sizeList;
    });
    state.orderItemInfo = group;
    state.orderLabelList.clear();
    state.getSupplierLabelInfo(
      factoryNumber: group[0].factoryNO ?? '',
      supplierNumber: group[0].supplierCode ?? '',
      deliveryOrderNumber: group[0].deliNo ?? '',
      success: (list) {
        state.bindingFactoryNO = group[0].factoryNO ?? '';
        _initLabelList(list);
        Get.to(() => const DeliveryOrderLabelBindingPage())?.then((v) {
          state.scannedLabelList.clear();
          refresh.call(v != null && (v as bool));
        });
      },
      error: (msg) => errorDialog(content: msg),
    );
  }

  void getLabelBindingStaging() {
    state.getLabelBindingStaging(
      success: (list) => _initLabelList(list),
      error: (msg) => msgDialog(content: msg),
    );
  }

  void addPiece({required String pieceNo}) {
    DeliveryOrderLabelInfo? outBox;
    try {
      outBox = state.orderLabelList
          .firstWhere((v) => v.pieceNo == pieceNo && v.isOutBoxLabel());
    } on StateError catch (_) {}
    var labels = <DeliveryOrderLabelInfo>[];
    if (outBox == null) {
      labels = state.orderLabelList.where((v) => v.pieceNo == pieceNo).toList();
    } else {
      labels = state.orderLabelList
          .where((v) => v.outBoxLabelNumber == outBox!.labelNumber)
          .toList();
    }
    _addLabels(labels: labels);
  }

  void scanLabel(String code) {
    if (code.isPallet()) {
      state.checkPallet(
        pallets: [code],
        success: (data) {
          if (data.item2!.first.palletExistence == 'X') {
            switch (data.item2!.first.palletState) {
              case '':
                state.targetPalletLabels=data.item1??[];
                state.palletNumber.value = code;
                break;
              case 'X':
                askDialog(
                    content:
                    'production_scan_warehouse_pallet_has_goods'.tr,
                    confirm: () {
                      state.targetPalletLabels=data.item1??[];
                      state.palletNumber.value = code;
                    }
                );
                break;
              case 'Y':
                showSnackBar(
                  message: 'sap_injection_molding_stock_in_pallet_occupied'.tr,
                  isWarning: true,
                );
                break;
            }
          } else {
            showSnackBar(
              message: 'sap_injection_molding_stock_in_pallet_not_exists'.tr,
              isWarning: true,
            );
          }
        },
        error: (msg) => errorDialog(content: msg),
      );
    } else {
      DeliveryOrderLabelInfo? outBox;
      try {
        outBox = state.orderLabelList
            .firstWhere((v) => v.labelNumber == code && v.isOutBoxLabel());
      } on StateError catch (_) {}
      var labels = <DeliveryOrderLabelInfo>[];
      if (outBox == null) {
        labels =
            state.orderLabelList.where((v) => v.labelNumber == code).toList();
      } else {
        labels = state.orderLabelList
            .where((v) => v.outBoxLabelNumber == code)
            .toList();
      }
      _addLabels(labels: labels);
    }
  }

  ///有权限
  ///有部分标签
  ///扫已绑定标签，标签变色
  ///扫未绑定标签，标签列表添加标签并变色
  ///没有标签
  ///扫未绑定标签，标签列表添加标签并变色
  ///提交时 要么都校验标签，要么都不校验标签

  ///没有权限
  ///有部分标签
  ///扫已绑定标签，标签变色
  ///扫未绑定标签，标签列表添加标签并变色
  ///没有标签
  ///扫未绑定标签，标签列表添加标签并变色
  void _addLabels({required List<DeliveryOrderLabelInfo> labels}) {
    if (labels.isEmpty) {
      errorDialog(
          content: 'delivery_order_label_check_order_not_have_this_label'.tr);
      return;
    }

    if (state.palletNumber.value.isNotEmpty) {

      var differentFactory = <String>[];
      var differentOrderType = <String>[];
      var differentCustomsDeclarationType = <String>[];
      for(var label in labels){
        if (!differentFactory.contains(label.factoryName)) {
          differentFactory.add(label.factoryName??'');
        }
        if (!differentOrderType.contains(label.orderType)) {
          differentOrderType.add(label.orderType??'');
        }
        if (!differentCustomsDeclarationType.contains(label.customsDeclarationType)) {
          differentCustomsDeclarationType.add(label.customsDeclarationType??'');
        }
      }
      for (var tLabel in state.targetPalletLabels) {
        if (!differentFactory.contains(tLabel.factoryName)) {
          differentFactory.add(tLabel.factoryName??'');
        }
        if (!differentOrderType.contains(tLabel.orderType)) {
          differentOrderType.add(tLabel.orderType??'');
        }
        if (!differentCustomsDeclarationType.contains(tLabel.customsDeclarationType)) {
          differentCustomsDeclarationType.add(tLabel.customsDeclarationType??'');
        }
      }
      if (differentFactory.length > 1) {
        errorDialog(
          content: 'delivery_order_label_factory_mismatch'.tr
        );
        return;
      }
      if (differentOrderType.length > 1) {
        errorDialog(
          content: 'delivery_order_label_order_type_mismatch'.tr,
        );
        return;
      }
      if (differentCustomsDeclarationType.length > 1) {
        errorDialog(
          content: 'delivery_order_label_customs_type_mismatch'.tr,
        );
        return;
      }

      var scannedChecked = state.scannedLabelList.where((v) =>
      v.isChecked.value && v.palletNo.value == state.palletNumber.value);
      if (scannedChecked.isNotEmpty) {
        var differentFactory = <DeliveryOrderLabelInfo>[];
        var differentOrderType = <DeliveryOrderLabelInfo>[];
        var differentCustomsDeclarationType = <DeliveryOrderLabelInfo>[];
        for (var l in labels) {
          if (l.factoryName != scannedChecked.first.factoryName) {
            differentFactory.add(l);
          }
          if (l.orderType != scannedChecked.first.orderType) {
            differentOrderType.add(l);
          }
          if (l.customsDeclarationType !=
              scannedChecked.first.customsDeclarationType) {
            differentCustomsDeclarationType.add(l);
          }
        }

        if (differentFactory.isNotEmpty) {
          errorDialog(
            content:
                'delivery_order_label_check_label_different_factory'.trArgs(
              [differentFactory.map((v) => v.pieceNo).join('、')],
            ),
          );
          return;
        }
        if (differentOrderType.isNotEmpty) {
          errorDialog(
            content:
                'delivery_order_label_check_label_different_order_type'.trArgs(
              [differentOrderType.map((v) => v.pieceNo).join('、')],
            ),
          );
          return;
        }
        if (differentCustomsDeclarationType.isNotEmpty) {
          errorDialog(
            content:
                'delivery_order_label_check_label_different_customs_declaration_type'
                    .trArgs(
              [differentCustomsDeclarationType.map((v) => v.pieceNo).join('、')],
            ),
          );
          return;
        }
      }
    }

    if (labels.every((v) => state.scannedLabelList.contains(v))) {
      if (labels.every((v) => v.isChecked.value)) {
        if (labels.first.palletNo.value == state.palletNumber.value) {
          errorDialog(content: 'delivery_order_label_check_label_scanned'.tr);
        } else {
          var pallet = labels.first.palletNo.value;
          for (var l in labels) {
            l.palletNo.value = state.palletNumber.value;
          }
          successDialog(
            content: 'delivery_order_label_change_pallet_no_success'.trArgs([
              pallet,
              state.palletNumber.value,
            ]),
          );
        }
      } else {
        for (var v in labels) {
          v.isChecked.value = true; //标记为已查验
          v.palletNo.value = state.palletNumber.value;
        }
      }
      return;
    }

    var labelData = <DeliveryOrderLabelInfo>[
      for (var label in labels)
        if (!state.scannedLabelList.contains(label)) label
    ];
    var materialNumberList = <String>[];
    state.materialList.forEach((k, v) {
      for (var v2 in v.keys) {
        materialNumberList.add('$k$v2');
      }
    });
    var labelMaterialList = <String>[];
    for (var v in labelData) {
      labelMaterialList.add('${v.materialCode}${v.size}');
    }
    if (materialNumberList.toSet().containsAll(labelMaterialList.toSet())) {
      for (var label in labelData) {
        double sizeMax =
            state.materialList[label.materialCode]![label.size] ?? 0;
        double sizeTotal = 0.0;
        if (state.scannedLabelList.isNotEmpty) {
          for (var v in state.scannedLabelList
              .where((v) => v.sizeMaterial() == label.sizeMaterial())) {
            sizeTotal = sizeTotal.add(v.commonQty ?? 0);
          }
        }
        double quantity = 0;
        for (var v in labelData
            .where((v) => v.sizeMaterial() == label.sizeMaterial())) {
          quantity = quantity.add(v.commonQty ?? 0);
        }

        if (sizeTotal.add(quantity) > sizeMax) {
          errorDialog(
              content: 'delivery_order_label_check_label_qty_exceed'.tr);
        } else {
          state.scannedLabelList.add(label
            ..isChecked.value = true
            ..palletNo.value = state.palletNumber.value);
        }
      }
    } else {
      errorDialog(content: 'delivery_order_label_check_has_other_material'.tr);
    }
  }

  void deletePiece({required DeliveryOrderLabelInfo pieceInfo}) {
    state.scannedLabelList.removeWhere((v) => v.pieceNo == pieceInfo.pieceNo);
  }

  void stagingLabelBinding() {
    state.stagingLabelBinding(
      success: (msg) => successDialog(content: msg),
      error: (msg) => errorDialog(content: msg),
    );
  }

  List<List<String>> getScannedMaterialsInfo() {
    var returnList = <List<String>>[];
    groupBy(state.scannedLabelList,
        (v) => '(${v.materialCode})${v.materialName}').forEach((k, v) {
      returnList.add([
        k,
        v
                .map((v) => v.commonQty ?? 0)
                .reduce((a, b) => a.add(b))
                .toShowString() +
            (v[0].commonUnit ?? ''),
      ]);
    });
    return returnList;
  }

  void submitLabelBinding() {
    for (var ml in state.materialList.entries) {
      var materialCode = ml.key;
      var sizeList = ml.value;
      for (var sl in sizeList.entries) {
        var size = sl.key;
        var qty = sl.value;
        var total = state.scannedLabelList
            .where((v2) => v2.sizeMaterial() == '$materialCode$size')
            .map((v3) => v3.commonQty ?? 0)
            .reduce((a, b) => a.add(b));
        if (total > qty) {
          errorDialog(content: 'delivery_order_label_check_qty_exceed_tips'.tr);
          return;
        }
        if (total < qty) {
          errorDialog(
              content: 'delivery_order_label_check_qty_insufficient'.tr);
          return;
        }
      }
    }
    Get.to(() => const LabelDetailPage())?.then((v) {
      if (v != null) {
        state.submitLabelBinding(
          storageLocation: (v as List)[0],
          inspectorNumber: (v)[1],
          success: (msg) => successDialog(
            content: msg,
            back: () => Get.back(result: true),
          ),
          error: (msg) => errorDialog(content: msg),
        );
      }
    });
  }

  double getMaterialsTotal(String materialCode) =>
      state.materialList[materialCode]?.values.reduce((a, b) => a.add(b)) ?? 0;

  double getScanProgress(String materialCode) {
    var progress = 0.0;
    for (var v in state.scannedLabelList
        .where((v) => v.materialCode == materialCode)) {
      if (v.isChecked.value) {
        progress = progress.add(v.commonQty ?? 0);
      }
    }
    return progress;
  }

  double getSizeScanProgress(String materialCode, String size) {
    var progress = 0.0;
    for (var v in state.scannedLabelList
        .where((v) => v.materialCode == materialCode && v.size == size)) {
      if (v.isChecked.value) {
        progress = progress.add(v.commonQty ?? 0);
      }
    }
    return progress;
  }

  List<Map<String, List<dynamic>>> getLabelList() {
    var labelList = <Map<String, List<dynamic>>>[];
    groupBy(state.scannedLabelList, (v) => v.materialCode ?? '')
        .forEach((materialCode, list) {
      var sizeList = [];
      groupBy(list, (v) => v.size ?? '').forEach((size, labels) {
        double sizeTotal = state.materialList[materialCode]![size]!;
        sizeList.add([size, sizeTotal, labels.obs]);
      });
      labelList.add({materialCode: sizeList});
    });
    return labelList;
  }

  List<Map<String, RxList<DeliveryOrderLabelInfo>>> getPalletList() {
    var labelList = <Map<String, RxList<DeliveryOrderLabelInfo>>>[];
    groupBy(state.scannedLabelList, (v) => v.palletNo.value).forEach((pallet, pList) {
      labelList.add({pallet: pList.obs});
    });
    return labelList;
  }

  bool isCanSubmitBinding() =>
      state.scannedLabelList.isNotEmpty &&
      (state.scannedLabelList.every((v) => v.isChecked.value));

  void selectAllChecked(bool select) {
    state.selectAllChecked.value = select;
    state.deliveryOrderList
        .where((v) =>
            v.first.isGenerate.isNullOrEmpty() &&
            !v.first.inspector.isNullOrEmpty())
        .forEach((v) {
      for (var item in v) {
        item.isSelected.value = select;
      }
    });
  }

  bool checkStockIn() {
    var isStock = false;
    //26 年 3 月 31 张幸民提的修改
    if (state.deliveryOrderList
        .expand((v) => v)
        .where((v2) => v2.isSelected.value)
        .every((v2) => v2.isPackingMaterials == true)) {
      //即入即出的可以直接入库
      isStock = true;
    } else if (state.deliveryOrderList
        .expand((v) => v)
        .where((v2) => v2.isSelected.value)
        .every((v2) => v2.isExempt == true && v2.isPackingMaterials == false)) {
      //非即入即出 免检 可以入库
      isStock = true;
    } else {
      //其他情况不可以
      isStock = false;
    }
    return isStock;
  }


}
