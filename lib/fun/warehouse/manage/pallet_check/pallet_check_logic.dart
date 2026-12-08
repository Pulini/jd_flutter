import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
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
      if (state.labelList.any((v) => v.any((v2) => v2.isExisted(code)))) {
        for (var group in state.labelList) {
          if (group.first.outBoxLabelNumber == '') {
            for (var v in group) {
              if (v.labelNumber == code) {
                v.isSelect.value = true;
              }
            }
          } else {
            if (group.any((v) => v.isExisted(code))) {
              for (var v in group) {
                v.isSelect.value = true;
              }
            }
          }
        }
        for (var group in state.labelList) {
          for (var v in group) {
            debugPrint('pieceNo:${v.pieceNo}  isSelect: ${v.isSelect.value}');
          }
        }
      } else {
        errorDialog(content: '此件货不属于当前托盘！');
        return;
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

  bool checkLabel(
      List<SapPalletDetailInfo> labels, List<SapPalletDetailInfo> newLabels) {
    var customsDeclarationTypeList = <String>[];
    var orderTypeList = <String>[];
    var factoryList = <String>[];
    for (var label in [...labels, ...newLabels]) {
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
        if (checkLabel([for (var group in state.labelList) ...group], list)) {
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

  void moveOutScan({
    required String code,
    void Function(String)? callback,
  }) {
    if (code.isPallet() && code != state.palletNo.value) {
      state.getPalletInfo(
        pallet: code,
        labelId: '',
        success: (list) => state.palletAvailable.value =
            checkLabel([for (var group in state.labelList) ...group], list),
        error: (msg) {
          state.palletAvailable.value = false;
          errorDialog(content: msg);
        },
      );
      callback?.call(code);
    } else {
      state.palletAvailable.value = false;
      callback?.call('');
    }
  }

  void moveOut(String palletNo, Function() back) {
    var list = <List<String>>[];
    var dataList = <SapPalletDetailInfo>[];
    var removeList = <SapPalletDetailInfo>[];
    for (var outBox in state.labelList) {
      dataList.addAll(outBox);
      for (var item in outBox.where((v) => v.isSelect.value)) {
        list.addAll({
          [palletNo, item.pieceNo ?? '']
        });
        removeList.add(item);
      }
    }
    state.partManage(
      list: list,
      operate: palletNo.isNotEmpty ? '03' : '01',
      success: (msg) {
        back.call();
        successDialog(content: msg);
        dataList.removeWhere((v) => removeList.contains(v));
        state.labelList.value =
            groupBy(dataList, (v) => v.outBoxLabelNumber).values.toList();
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
    if (checkLabel([for (var group in state.labelList) ...group],
        [for (var group in state.newLabelList) ...group])) {
      var list = <List<String>>[
        for (var item in state.newLabelList)
          ...item.map((v) => [state.palletNo.value, v.pieceNo ?? ''])
      ];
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
/// 托盘分组标题：单件显示件号，散件显示「散件货 已核对数 / 总数」
///
/// 使用说明：
/// - 当分组无外箱标签号且成员多于 1 个时，按件号再分组统计，文案走多语言
///   `pallet_check_loose_parts`（`%s / %s` 两个占位分别为已勾选数与总数）；
/// - 其余情况返回件号（单件）或外箱标签件号。
String palletTitle(List<SapPalletDetailInfo> group) {
  if (group.first.outBoxLabelNumber?.isEmpty == true && group.length > 1) {
    var partList = groupBy(group, (v) => v.labelNumber).values.toList();
    var selectCount =
        partList.where((v) => v.every((v2) => v2.isSelect.value)).length;
    return 'pallet_check_loose_parts'
        .trArgs([selectCount.toString(), partList.length.toString()]);
  }
  return group.length == 1
      ? '${group.first.pieceNo}'
      : '${group.first.outBoxLabelPieceNo}';
}
