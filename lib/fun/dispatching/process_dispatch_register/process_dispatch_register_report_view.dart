import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/process_dispatch_register_info.dart';
import 'package:jd_flutter/fun/dispatching/process_dispatch_register/process_dispatch_register_dialog.dart';
import 'package:jd_flutter/fun/dispatching/process_dispatch_register/process_dispatch_register_logic.dart';
import 'package:jd_flutter/fun/dispatching/process_dispatch_register/process_dispatch_register_state.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/scanner.dart';

/// 工序派工登记-报表视图：汇总已登记派工数据
///
/// 使用说明：由登记页内嵌展示，也可作为独立路由打开；数据取自 `ProcessDispatchRegisterLogic`。
class ProcessDispatchRegisterReportView extends StatefulWidget {
  const ProcessDispatchRegisterReportView({super.key});

  @override
  State<ProcessDispatchRegisterReportView> createState() =>
      _ProcessDispatchRegisterReportViewState();
}

class _ProcessDispatchRegisterReportViewState
    extends State<ProcessDispatchRegisterReportView> {
  final ProcessDispatchRegisterLogic logic =
      Get.find<ProcessDispatchRegisterLogic>();
  final ProcessDispatchRegisterState state =
      Get.find<ProcessDispatchRegisterLogic>().state;

  Widget _item(ProcessDispatchLabelInfo data) =>
      _ProcessDispatchReportItem(data: data, state: state, setStateFn: setState);

  @override
  void initState() {
    pdaScanner(scan: (code) => logic.scanCode(code));
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: 'dispatching_register_title'.tr,
      actions: [TextButton(onPressed: () {}, child: Text('dispatching_register_clear'.tr))],
      body: Column(
        children: [
          Expanded(
            child: Obx(() => ListView.builder(
                  itemCount: state.barCodeList.length,
                  itemBuilder: (c, i) => _item(state.barCodeList[i]),
                )),
          ),
          SizedBox(
            width: double.maxFinite,
            child: Obx(
              () => CombinationButton(
                isEnabled: state.barCodeList.isNotEmpty,
                text: 'dispatching_register_submit'.tr,
                click: () {
                  if (checkUserPermission('1052502')) {
                    logic.submitReport();
                  } else {
                    errorDialog(content: 'dispatching_register_no_permission'.tr);
                  }
                },
              ),
            ),
          )
        ],
      ),
    );
  }
}

/// 派工登记报表行（按分组渲染派工明细）
class _ProcessDispatchReportItem extends StatelessWidget {
  final ProcessDispatchLabelInfo data;
  final ProcessDispatchRegisterState state;
  final void Function(VoidCallback fn) setStateFn;

  const _ProcessDispatchReportItem({
    required this.data,
    required this.state,
    required this.setStateFn,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => reportDialog(data, () => setStateFn(() {})),
      onLongPress: () => askDialog(
        content: 'dispatching_register_confirm_delete_label'.tr,
        confirm: () => state.barCodeList.remove(data),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey, width: 2),
          gradient: LinearGradient(
            colors: [
              data.isReported.value ? Colors.red.shade100 : Colors.blue.shade50,
              Colors.white
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Row(
          children: [
            Expanded(
                child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text(data.instructions ?? '')),
                    Text('${data.empName}(${data.empNumber})')
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: Text(data.processName ?? '')),
                    Text(
                        '${data.qty.toString()}/${data.boxCapacity.toShowString()}')
                  ],
                ),
              ],
            )),
            Checkbox(
              value: data.isSelected.value,
              onChanged: (v) => data.isSelected.value = v!,
            ),
          ],
        ),
      ),
    );
  }
}
