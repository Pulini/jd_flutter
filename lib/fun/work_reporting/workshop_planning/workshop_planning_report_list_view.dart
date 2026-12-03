import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/workshop_planning_info.dart';
import 'package:jd_flutter/fun/work_reporting/workshop_planning/workshop_planning_logic.dart';
import 'package:jd_flutter/fun/work_reporting/workshop_planning/workshop_planning_state.dart';

import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';

/// 车间排产-报工记录列表页：查看已提交的排产报工
///
/// 使用说明：作为独立路由打开，复用 `WorkshopPlanningLogic`。
class WorkshopPlanningReportListPage extends StatefulWidget {
  const WorkshopPlanningReportListPage({super.key});

  @override
  State<WorkshopPlanningReportListPage> createState() =>
      _WorkshopPlanningReportListPageState();
}

class _WorkshopPlanningReportListPageState
    extends State<WorkshopPlanningReportListPage> {
  final WorkshopPlanningLogic logic = Get.find<WorkshopPlanningLogic>();
  final WorkshopPlanningState state = Get.find<WorkshopPlanningLogic>().state;

  @override
  Widget build(BuildContext context) {
    return pageBody(
      body: Obx(() => ListView.builder(
            itemCount: state.reportList.length,
            itemBuilder: (c, i) => _WorkshopReportListItem(
              data: state.reportList[i],
              onTap: () => logic.getReportDetailInfo(state.reportList[i].groupPayInterID ?? -1),
              onDelete: () => logic.deleteReportInfo(state.reportList[i].groupPayInterID ?? -1),
            ),
          )),
    );
  }
}

/// 排产报工记录列表项（展示单据与报工明细，点击可查看/删除）
class _WorkshopReportListItem extends StatelessWidget {
  final WorkshopPlanningReportInfo data;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _WorkshopReportListItem({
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
            colors: [
              Colors.green.shade100,
              Colors.blue.shade100,
            ],
          ),
          border: Border.all(
            color: Colors.blue,
            width: 2,
          ),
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
                      textSpan(
                        hint: 'workshop_planning_doc_no_colon'.tr,
                        text: data.number ?? '',
                        textColor: Colors.green.shade700,
                      ),
                      textSpan(
                        hint: 'workshop_planning_material_colon'.tr,
                        maxLines: 2,
                        text: data.materialName ?? '',
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${'workshop_planning_production_no'.tr}${data.planTrackingNumber}',
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '${'workshop_planning_report_date_colon'.tr}${data.date}',
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${'workshop_planning_process_colon'.tr}${data.processName}',
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '${'workshop_planning_complete_qty_colon'.tr}${data.finishQty.toShowString()}',
                            ),
                          ),
                        ],
                      ),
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
