import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/bar_code.dart';
import 'package:jd_flutter/bean/http/response/process_modify_info.dart';
import 'package:jd_flutter/bean/http/response/sap_picking_info.dart';
import 'package:jd_flutter/bean/http/response/scan_process_info.dart';
import 'package:jd_flutter/bean/http/response/worker_info.dart';
import 'package:jd_flutter/fun/warehouse/code_list_report/code_list_report_view.dart';
import 'package:jd_flutter/fun/warehouse/in/process_report/process_report_store_state.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';

class ProcessReportStoreLogic extends GetxController {
  final ProcessReportStoreState state = ProcessReportStoreState();

  var textNumber = TextEditingController(); //实际数量

  var inputNumber = [
    FilteringTextInputFormatter.allow(RegExp('[0-9]')),
  ];

  //添加条码
  void scanCode(String code) {
    if (state.barCodeList.any((v) => v.code == code)) {
      showSnackBar(message: 'production_scan_have_barcode'.tr, isWarning: true);
    } else {
      if (code.isPallet()) {
        checkPallet(
          // pallet: code,
          // success: () =>state.palletNumber.value = code,
          pallets: [code],
          success: (data) {
            if (data.item2!.first.palletExistence == 'X') {
              switch (data.item2!.first.palletState) {
                case '':
                  state.palletNumber.value = code;
                  break;
                case 'X':
                  askDialog(
                      content:
                      'production_scan_warehouse_pallet_has_goods'.tr,
                      confirm: () {
                        state.palletNumber.value = code;
                      }
                  );
                  break;
                case 'Y':
                  showSnackBar(
                      message: 'production_scan_used_pallets'.tr,
                      isWarning: true);
                  break;
              }
            } else {
              showSnackBar(
                  message: 'production_scan_not_exist'.tr, isWarning: true);
            }
          },
          error: (msg) => errorDialog(content: msg),
        );
        return;
      }
      BarCodeInfo(
        code: code,
        type: BarCodeReportType.processReportInStock.text,
      )
        ..palletNo = state.palletNumber.value
        ..isUsed = state.usedList.contains(code)
        ..save(callback: (newBarCode) {
          state.barCodeList.add(newBarCode);
        });
    }
  }

  //删除对应条码
  void deleteCode(BarCodeInfo barCodeList) {
    barCodeList.deleteByCode(callback: () {
      state.barCodeList.remove(barCodeList);
    });
  }

  // SAP升级期间临时使用
  // void checkPallet({
  //   required String pallet,
  //   required Function() success,
  //   required Function(String) error,
  // }) {
  //
  //   httpGet(
  //   loading: 'production_scan_obtaining_tray_information'.tr,
  //   method: webApiMesGetPallet,
  //   params: {
  //     'FTRAYNO':pallet
  //   },
  //   ).then((response) {
  //     if (response.resultCode == resultSuccess) {
  //       success.call();
  //     } else {
  //       error.call(response.message ?? 'query_default_error'.tr);
  //     }
  //   });
  // }

  //验证托盘
  void checkPallet({
    required List<String> pallets,
    required Function(PalletDetailInfo) success,
    required Function(String) error,
  }) {
    sapPost(
      loading: 'production_scan_obtaining_tray_information'.tr,
      method: webApiSapGetPalletList,
      body: {
        'WERKS': userInfo?.sapFactory,
        'LGORT': userInfo?.defaultStockNumber,
        'ZTRAY_CFM': 'X',
        'ITEM': [
          for (var pallet in pallets)
            {
              'ZLOCAL': '',
              'ZFTRAYNO': pallet,
              'BQID': '',
              'SATNR': '',
              'MATNR': '',
              'SIZE1': '',
              'ZVBELN_ORI': '',
              'KDAUF': '',
            }
        ]
      },
    ).then((response) {
      if (response.resultCode == resultSuccess) {
        success.call(PalletDetailInfo.fromJson(response.data));
      } else {
        error.call(response.message ?? 'query_default_error'.tr);
      }
    });
  }

  //获得已入库条形码数据
  void getBarCodeStatusByDepartmentID({
    required Function() refresh,
  }) {
    httpGet(method: webApiGetBarCodeStatusByDepartmentID, params: {
      'Type': BarCodeReportType.processReportInStock.text,
      'DepartmentID': userInfo?.departmentID,
    }).then((response) {
      if (response.resultCode == resultSuccess) {
        state.usedList.clear();
        var list = <UsedBarCodeInfo>[
          for (var i = 0; i < response.data.length; ++i)
            UsedBarCodeInfo.fromJson(response.data[i])
        ];

        for (var i = 0; i < list.length; ++i) {
          state.usedList.add(list[i].barCode.toString());
        }

        for (var data in state.barCodeList) {
          data.isUsed = state.usedList.contains(data.code);
        }
        refresh.call();
      } else {
        showSnackBar(
            title: 'dialog_default_title_information'.tr,
            message: response.message ?? '');
        refresh.call();
      }
    });
  }

  //提交工序汇报入库
  void submit({
    required WorkerInfo worker,
    required bool isSingle,
    required List<BarCodeProcessInfo> processList,
  }) {
    state.getBarCodeStatus(
      processFlowID: processList.first.processFlowID ?? 0,
      processName: processList.first.processNodeName ?? '',
      success: (data) {
        for (var v in state.barCodeList) {
          if ((data.list2 ?? []).any((v2) => v2.barCode == v.code)) {
            v.isUsed = true;
          }
          ScanProcessReportSub1Info? item =
              data.list1?.firstWhereOrNull((v2) => v2.barCode == v.code);
          if (item != null) {
            v.department = item.name;
          }
        }
        if (state.barCodeList.every((v) => v.isUsed)) {
          state.barCodeList.refresh();
          errorDialog(content: 'process_report_store_no_barcode'.tr);
        } else {
          state.getBarCodeReport(
            processFlowID: processList.first.processFlowID ?? 0,
            processNodeName: processList.map((v)=>v.processNodeName).join(','),
            success: (report) {
              Get.to(
                () => const CodeListReportPage(),
                arguments: {'reportData': report},
              )?.then((v) {
                if (v != null) {
                  state.submitBarCode(
                    worker: worker,
                    isSingle:isSingle,
                    processList: processList,
                    success: (msg) {
                      clearBarCodeList();
                      successDialog(content: msg);
                    },
                    error: (msg) => errorDialog(content: msg),
                  );
                }
              });
            },
            error: (msg) => errorDialog(content: msg),
          );
        }
      },
      error: (msg) => errorDialog(content: msg),
    );
  }

  //清空条码
  void clearBarCodeList() {
    BarCodeInfo.clear(
      type: BarCodeReportType.processReportInStock.text,
      callback: (v) {
        if (v == state.barCodeList.length) {
          state.barCodeList.clear();
        } else {
          showSnackBar(
            message: 'process_report_store_delete_failed'.tr,
            isWarning: true,
          );
        }
      },
    );
  }

  //清理展示的内容
  void clearModifyList() {
    state.modifyList.clear();
  }

  //  输入数量
  void showInputDialog({
    required String title,
    Function(String)? confirm,
    Function()? cancel,
  }) {
    Get.dialog(
      PopScope(
        //拦截返回键
        canPop: false,
        child: AlertDialog(
          title: Text(title,
              style: const TextStyle(
                  color: Colors.black, fontWeight: FontWeight.bold)),
          content: CupertinoTextField(
            inputFormatters: inputNumber,
            controller: textNumber,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                if (textNumber.text.toString().isEmpty) {
                  showSnackBar(
                      message:
                          'process_report_store_modify_input_real_number'.tr);
                } else {
                  Get.back();
                  confirm?.call(textNumber.text.toString());
                }
              },
              child: Text('dialog_default_confirm'.tr),
            ),
            TextButton(
              onPressed: () {
                Get.back();
                cancel?.call();
              },
              child: Text(
                'dialog_default_cancel'.tr,
                style: const TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
      barrierDismissible: false, //拦截dialog外部点击
    );
  }

  //获取工序汇报入库的条码信息
  void modifyAdd(String code) {
    if (code.isNotEmpty) {
      httpPost(
        method: webApiGetBarCodeInfo,
        loading: 'process_report_store_modify_reading_database'.tr,
        body: {
          'BarCodeList': [code],
        },
      ).then((response) {
        if (response.resultCode == resultSuccess) {
          var list = <ProcessModifyInfo>[
            for (var i = 0; i < response.data.length; ++i)
              ProcessModifyInfo.fromJson(response.data[i])
          ];

          state.modifyList.value = list;
        } else {
          errorDialog(content: response.message);
        }
      });
    } else {
      showSnackBar(message: 'process_report_store_modify_scan_real_barcode'.tr);
    }
  }

  //工序汇报入库，提交贴标数据
  void updateBarCodeInfo({
    String? code,
    required Function(String) success,
  }) {
    httpPost(
      method: webApiUpdateBarCodeInfo,
      loading: 'process_report_store_modify_reading_database'.tr,
      body: {
        [
          for (var i = 0; i < state.modifyList.length; ++i)
            {
              'BarCode': state.modifyList[i].barCode,
              'Size': state.modifyList[i].size,
              'MustQty': state.modifyList[i].mustQty,
              'Qty': state.modifyList[i].qty,
            }
        ]
      },
    ).then((response) {
      if (response.resultCode == resultSuccess) {
        success.call(response.message ?? '');
      } else {
        errorDialog(content: response.message);
      }
    });
  }

  void setModifyList(String realQty, ProcessModifyInfo data) {
    for (var i = 0; i < state.modifyList.length; ++i) {
      if (state.modifyList[i].barCode == data.barCode) {
        state.modifyList[i].qty = realQty;
      }
    }
  }

}
