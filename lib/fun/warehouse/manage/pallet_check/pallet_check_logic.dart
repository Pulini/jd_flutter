import 'package:collection/collection.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/sap_picking_info.dart';
import 'package:jd_flutter/fun/warehouse/manage/pallet_check/pallet_check_move_in_view.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/web_page.dart';

import 'pallet_check_state.dart';

class PalletCheckLogic extends GetxController {
  final PalletCheckState state = PalletCheckState();

  void scan(String code) {
    if (code.isPallet()) {
      state.getPalletInfo(
        pallet: code,
        labelId: '',
        success: (list) {
          state.palletNo.value = code;
          state.labelList.value =
              groupBy(list, (v) => v.outBoxLabelNumber).values.toList();
        },
        error: (msg) => errorDialog(content: msg),
      );
    } else {
      for (var group in state.labelList) {
        if (group.first.outBoxLabelNumber == '') {
          for (var v in group) {
            if (v.labelNumber == code) {
              v.isSelect.value = true;
              break;
            }
          }
        } else {
          if (group.any((v) => v.isExisted(code))) {
            for (var v in group) {
              v.isSelect.value = true;
            }
            break;
          }
        }
      }
      if (state.labelList.isNotEmpty &&
          state.labelList.every((v) => v.every((v) => v.isSelect.value))) {
        successDialog(content: 'pallet_check_all_verified'.tr);
      }
    }
  }

  void clearLabels() {
    if (state.labelList.isNotEmpty) {
      askDialog(
        content: 'pallet_check_confirm_clear'.tr,
        confirm: () {
          state.labelList.clear();
          state.palletNo.value = '';
        },
      );
    }
  }

  void print() {
    Get.to(() => OnLinePrinter(palletList: [state.palletNo.value]));
  }

  bool checkLabel(List<List<SapPalletDetailInfo>> newLabels) {
    var customsDeclarationTypeList = <String>[];
    var orderTypeList = <String>[];
    var factoryList = <String>[];
    for (var group in [...state.labelList, ...newLabels]) {
      for (var label in group) {
        if (!customsDeclarationTypeList
            .contains(label.customsDeclarationType ?? '')) {
          customsDeclarationTypeList.add(label.customsDeclarationType ?? '');
        }
        if (!orderTypeList.contains(label.orderType ?? '')) {
          orderTypeList.add(label.orderType ?? '');
        }
        if (!factoryList.contains(label.factory ?? '')) {
          factoryList.add(label.factory ?? '');
        }
      }
    }

    if (customsDeclarationTypeList.length > 1) {
      errorDialog(content: 'pallet_check_different_customs_declaration'.tr);
      return false;
    }

    if (orderTypeList.length > 1) {
      errorDialog(content: 'pallet_check_different_order_type'.tr);
      return false;
    }

    if (factoryList.length > 1) {
      errorDialog(content: 'pallet_check_different_factory'.tr);
      return false;
    }

    return true;
  }

  void moveInScan(String code) {
    if (code == state.palletNo.value) {
      errorDialog(content: 'pallet_check_scan_other_pallet'.tr);
      return;
    }
    var bigList = <SapPalletDetailInfo>[];
    for (var v in [...state.labelList, ...state.newLabelList]) {
      bigList.addAll(v);
    }
    if (bigList.any((v) => v.isExisted(code))) {
      errorDialog(content: 'pallet_check_label_already_in_pallet'.tr);
      return;
    }
    state.getPalletInfo(
      pallet: code.isPallet() ? code : '',
      labelId: code.isPallet() ? '' : code,
      success: (list) {
        bigList.addAll(list);
        if (checkLabel([list])) {
          state.newLabelList.value =
              groupBy(bigList, (v) => v.outBoxLabelNumber).values.toList()
                ..forEach((group) {
                  if (group.any((v) => v.isSelect.value)) {
                    for (var label in group) {
                      label.isSelect.value = true;
                    }
                  }
                });
        }
      },
      error: (msg) => errorDialog(content: msg),
    );
  }

  void deleteLabel(int i) {
    state.newLabelList.removeAt(i);
  }

  void moveOutScan(
      {required String code, required String Function() callback}) {
    if (code.isPallet()) {
      state.getPalletInfo(
        pallet: code,
        labelId: '',
        success: (list) => callback.call(),
        error: (msg) => errorDialog(content: msg),
      );
    }
  }

  void moveOut(String palletNo, Function() back) {
    var list = <List<String>>[];
    var dataList = <SapPalletDetailInfo>[];
    var removeList = <SapPalletDetailInfo>[];
    for (var outBox in state.labelList) {
      dataList.addAll(outBox);
      for (var item in outBox.where((v)=>v.isSelect.value)) {
        list.addAll({[palletNo, item.pieceNo ?? '']});
        removeList.add(item);
      }
    }
    state.partManage(
      list: list,
      operate: palletNo.isNotEmpty ? '03' : '01',
      success: (msg) {
        back.call();
        successDialog(content: msg);
        dataList.removeWhere((v)=>removeList.contains(v));
        state.labelList.value = groupBy(dataList, (v) => v.outBoxLabelNumber).values.toList();
      },
      error: (msg) => errorDialog(content: msg),
    );
  }

  void clearNewLabels() {
    if (state.newLabelList.isNotEmpty) {
      askDialog(
        content: 'pallet_check_confirm_clear'.tr,
        confirm: () {
          state.newLabelList.clear();
        },
      );
    }
  }

  void moveIn() {
    if (checkLabel(state.newLabelList)) {
      var list = <List<String>>[];
      for (var item in state.newLabelList) {
        list.addAll(item.map((v) => [state.palletNo.value, v.pieceNo ?? '']));
      }
      state.partManage(
        list: list,
        operate: '02',
        success: (msg) {
          successDialog(content: msg);
          state.labelList.addAll(state.newLabelList);
        },
        error: (msg) => errorDialog(content: msg),
      );
    }
  }

  void moveInBack(Function() back) {
    Get.to(() => const PalletCheckMoveInPage())?.then((v) {
      state.newLabelList.clear();
      scan(state.palletNo.value);
      back.call();
    });
  }
}
