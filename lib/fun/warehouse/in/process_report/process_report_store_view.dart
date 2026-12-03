import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/fun/warehouse/in/process_report/process_report_store_dialog.dart';
import 'package:jd_flutter/fun/warehouse/in/process_report/process_report_store_logic.dart';
import 'package:jd_flutter/fun/warehouse/in/process_report/process_report_store_modify_view.dart';
import 'package:jd_flutter/bean/http/response/bar_code.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/scanner.dart';

/// 工序报工入库页：扫描报工单并提交入库
///
/// 使用说明：作为独立路由打开；支持扫码累加与数量修改（跳转 `ProcessReportModifyPage`）。
class ProcessReportStorePage extends StatefulWidget {
  const ProcessReportStorePage({super.key});

  @override
  State<ProcessReportStorePage> createState() => _ProcessReportPageState();
}

class _ProcessReportPageState extends State<ProcessReportStorePage> {
  final logic = Get.put(ProcessReportStoreLogic());
  final state = Get.find<ProcessReportStoreLogic>().state;

  var refreshController = EasyRefreshController(controlFinishRefresh: true);
  var tecCode = TextEditingController();

  Container _item(BarCodeInfo code) {
    return Container(
      height: 40,
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.only(left: 5, right: 5),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
              width: 1, color: code.isUsed ? Colors.red : Colors.black)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, // 左侧内容左对齐
              children: [
                Text(
                  code.code.toString(),
                  style: TextStyle(
                      color: code.isUsed ? Colors.red.shade700 : Colors.black,
                      fontSize: 15),
                  overflow: TextOverflow.ellipsis,
                ),
                Visibility(
                  visible: (code.department ?? '').isNotEmpty,
                  child: Text(
                    code.department ?? '',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      color: Colors.blue.shade900,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    textAlign: TextAlign.left,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  code.isUsed ? 'production_scan_is_submit'.tr : '',
                  style: TextStyle(
                      color: code.isUsed ? Colors.red.shade700 : Colors.black,
                      fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
                IconButton(
                  onPressed: () => askDialog(
                    content: 'sale_scan_out_warehouse_delete_tips'.tr,
                    confirm: () => logic.deleteCode(code),
                  ),
                  icon: const Icon(
                    Icons.delete_forever,
                    color: Colors.red,
                    size: 20,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    maxWidth: 35,
                    maxHeight: 35,
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      actions: [
        Padding(
          padding: const EdgeInsets.only(top: 10, right: 30),
          child: InkWell(
            child: const Icon(Icons.menu, color: Colors.blueAccent),
            onTap: () {
              state.showClick.value = !state.showClick.value;
            },
          ),
        )
      ],
      body: EasyRefresh(
        controller: refreshController,
        header: const MaterialHeader(),
        onRefresh: () => logic.getBarCodeStatusByDepartmentID(refresh: () {
          refreshController.finishRefresh();
          refreshController.resetFooter();
        }),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: EditText(
                    hint: 'process_report_store_manual_input'.tr,
                    controller: tecCode,
                  ),
                ),
                InkWell(
                  child: const Icon(Icons.qr_code_scanner, color: Colors.grey),
                  onTap: () => Get.to(() => const Scanner())
                      ?.then((v) => logic.scanCode(v.toString())),
                ),
                const SizedBox(width: 5)
              ],
            ),
            Expanded(
              child: Obx(
                () => ListView.builder(
                  padding: const EdgeInsets.all(5),
                  itemCount: state.barCodeList.length,
                  itemBuilder: (BuildContext context, int index) =>
                      _item(state.barCodeList[index]),
                ),
              ),
            ),
            Obx(() => Padding(
                  padding: const EdgeInsets.only(left: 10, right: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      textSpan(
                        hint: 'process_report_is_scan'.tr,
                        text: state.barCodeList.length.toString(),
                      ),
                      textSpan(
                        hint: 'process_report_pallet_no'.tr,
                        text: state.palletNumber.value,
                      ),
                    ],
                  ),
                )),
            Obx(() => Visibility(
                  visible: state.showClick.value,
                  child: Row(
                    children: [
                      Expanded(
                          child: CombinationButton(
                        text: 'process_report_store_change'.tr,
                        click: () {
                          Get.to(() => const ProcessReportModifyPage())?.then((_)=>_scan());
                        },
                        combination: Combination.left,
                      )),
                      Expanded(
                          child: CombinationButton(
                        text: 'process_report_store_clear_list'.tr,
                        click: () {
                          askDialog(
                            content: 'code_list_report_sure_clean'.tr,
                            confirm: () {
                              logic.clearBarCodeList();
                            },
                          );
                        },
                        combination: Combination.right,
                      ))
                    ],
                  ),
                )),
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: CombinationButton(
                    text: 'process_report_store_manually_add'.tr,
                    click: () {
                      if (tecCode.text.isNotEmpty) logic.scanCode(tecCode.text);
                    },
                    combination: Combination.left,
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: CombinationButton(
                    text: 'process_report_store_submit_barcode'.tr,
                    click: () {
                      if(state.barCodeList.isNotEmpty){
                        checkBarCodeProcessDialog(
                          list: state.barCodeList,
                          submit: (w,i, p) {
                            logic.submit(worker: w,isSingle:i, processList: p);
                          },
                        );
                      }else{
                        errorDialog(content: 'process_report_store_no_barcode'.tr);
                      }
                    },
                    combination: Combination.right,
                  ),
                )
              ],
            )
          ],
        ),
      ),
    );
  }
  void _scan(){
    pdaScanner(
      scan: (code) {
        if (code.isNotEmpty && code != 'null') {
          logic.scanCode(code);
        }
      },
    );
  }

  @override
  void initState() {
    logic.getBarCodeStatusByDepartmentID(refresh: () {
      refreshController.finishRefresh();
      refreshController.resetFooter();
    });
    _scan();
    super.initState();
  }

  @override
  void dispose() {
    Get.delete<ProcessReportStoreLogic>();
    super.dispose();
  }
}
