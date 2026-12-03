import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/workshop_planning_info.dart';
import 'package:jd_flutter/fun/work_reporting/workshop_planning/workshop_planning_logic.dart';
import 'package:jd_flutter/fun/work_reporting/workshop_planning/workshop_planning_state.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';

/// 末道工序-报工记录列表页：查看已提交的末道工序报工
///
/// 使用说明：作为独立路由打开，复用 `WorkshopPlanningLogic`。
class LastProcessReportListPage extends StatefulWidget {
  const LastProcessReportListPage({super.key});

  @override
  State<LastProcessReportListPage> createState() =>
      _LastProcessReportListPageState();
}

class _LastProcessReportListPageState extends State<LastProcessReportListPage> {
  final WorkshopPlanningLogic logic = Get.find<WorkshopPlanningLogic>();
  final WorkshopPlanningState state = Get.find<WorkshopPlanningLogic>().state;

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: 'workshop_planning_report_list'.tr,
      body: Obx(() => ListView.builder(
            itemCount: state.lastProcessGroupPayList.length,
            itemBuilder: (c, i) => _LastProcessReportItem(
              data: state.lastProcessGroupPayList[i],
              onTap: () => logic.getLastProcessDetails(
                  state.lastProcessGroupPayList[i].groupPayInterID ?? -1),
              onDelete: () => logic.deleteLastProcessReportOrder(
                  id: state.lastProcessGroupPayList[i].groupPayInterID ?? -1),
            ),
          )),
    );
  }
}

/// 末道工序报工记录项
///
/// 使用说明：[data] 为分组报工数据；[onTap] 为点击查看回调；[onDelete] 为删除回调。
class _LastProcessReportItem extends StatelessWidget {
  final LastProcessGroupPayInfo data;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _LastProcessReportItem({
    required this.data,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomRight,
            colors: [Colors.green.shade100, Colors.blue.shade100],
          ),
          border: Border.all(color: Colors.blue, width: 2),
        ),
        margin: const EdgeInsets.all(5),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      textSpan(hint: 'workshop_planning_doc_no_colon'.tr, text: data.number ?? ''),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('${'workshop_planning_report_date_colon'.tr}${data.date}'),
                          Text('${'workshop_planning_complete_qty_colon'.tr}${data.finishQty.toShowString()}'),
                        ],
                      )
                    ],
                  ),
                ),
              ),
              Container(
                width: 30,
                height: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(7),
                    bottomRight: Radius.circular(7),
                  ),
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => askDialog(
                    content: 'workshop_planning_delete_report_order_confirm'.tr,
                    confirm: onDelete,
                  ),
                  icon: const Icon(Icons.delete_forever, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
