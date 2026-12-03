import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/production_dispatch_order_info.dart';
import 'package:jd_flutter/fun/dispatching/production_dispatch/production_dispatch_logic.dart';
import 'package:jd_flutter/widget/custom_widget.dart';

/// 生产派工-进度页：展示各派工单的生产进度
///
/// 使用说明：作为独立路由打开；进度以进度条展示。
class ProductionDispatchProgressPage extends StatefulWidget {
  const ProductionDispatchProgressPage({super.key});

  @override
  State<ProductionDispatchProgressPage> createState() =>
      _ProductionDispatchProgressPageState();
}

class _ProductionDispatchProgressPageState
    extends State<ProductionDispatchProgressPage> {
  final logic = Get.find<ProductionDispatchLogic>();
  final state = Get.find<ProductionDispatchLogic>().state;

  Widget _item(OrderProgressShowInfo data) =>
      _ProductionDispatchProgressItem(data: data);

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: 'dispatching_production_order_progress'.tr,
      body: Padding(
        padding: const EdgeInsets.only(left: 10, right: 10, bottom: 10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: state.orderProgressTableWeight.value,
            child: ListView.builder(
              itemCount: state.orderProgressList.length,
              itemBuilder: (c, i) {
                return state.orderProgressList[i].preCompensation
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: 35),
                        child: _item(state.orderProgressList[i]),
                      )
                    : _item(state.orderProgressList[i]);
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// 派工进度项（进度条 + 数量）
class _ProductionDispatchProgressItem extends StatelessWidget {
  final OrderProgressShowInfo data;

  const _ProductionDispatchProgressItem({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.itemType == 1) {
      return Row(
        children: [
          ExpandedFrameText(
            backgroundColor: Colors.white,
            textColor: Colors.red,
            maxLines: 2,
            isBold: true,
            flex: 34,
            text: data.material,
          ),
          ExpandedFrameText(
            backgroundColor: Colors.white,
            textColor: Colors.red,
            maxLines: 2,
            isBold: true,
            flex: 16,
            text: data.factoryType,
          ),
          ExpandedFrameText(
            backgroundColor: Colors.white,
            textColor: Colors.red,
            maxLines: 2,
            isBold: true,
            flex: data.sizeMax * 6 + 2,
            text: data.factory,
          ),
        ],
      );
    } else if (data.itemType == 2) {
      return Row(
        children: [
          ExpandedFrameText(
            backgroundColor: Colors.blue.shade50,
            flex: 14,
            text: data.mtoNo,
          ),
          ExpandedFrameText(
            alignment: Alignment.center,
            backgroundColor: Colors.blue.shade50,
            flex: 6,
            text: data.unit,
          ),
          ExpandedFrameText(
            alignment: Alignment.center,
            backgroundColor: Colors.blue.shade50,
            flex: 8,
            text: data.qty,
          ),
          for (var size in data.sizeData)
            ExpandedFrameText(
              alignment: Alignment.center,
              backgroundColor: Colors.blue.shade50,
              flex: 6,
              text: size,
            ),
          ExpandedFrameText(
            alignment: Alignment.center,
            backgroundColor: Colors.blue.shade50,
            flex: 8,
            text: data.inStockQty,
          ),
          ExpandedFrameText(
            alignment: Alignment.center,
            backgroundColor: Colors.blue.shade50,
            flex: 8,
            text: data.reportedQty,
          ),
          ExpandedFrameText(
            alignment: Alignment.center,
            backgroundColor: Colors.blue.shade50,
            flex: 8,
            text: data.priority,
          ),
        ],
      );
    } else if (data.itemType == 3) {
      return Row(
        children: [
          ExpandedFrameText(
            backgroundColor: Colors.white,
            flex: 14,
            text: data.mtoNo,
          ),
          ExpandedFrameText(
            alignment: Alignment.center,
            backgroundColor: Colors.white,
            flex: 6,
            text: data.unit,
          ),
          ExpandedFrameText(
            alignment: Alignment.centerRight,
            backgroundColor: Colors.white,
            flex: 8,
            text: data.qty,
          ),
          for (var size in data.sizeData)
            ExpandedFrameText(
              alignment: Alignment.centerRight,
              backgroundColor: Colors.white,
              flex: 6,
              text: size,
            ),
          ExpandedFrameText(
            alignment: Alignment.centerRight,
            backgroundColor: Colors.white,
            flex: 8,
            text: data.inStockQty,
          ),
          ExpandedFrameText(
            alignment: Alignment.centerRight,
            backgroundColor: Colors.white,
            flex: 8,
            text: data.reportedQty,
          ),
          ExpandedFrameText(
            alignment: Alignment.center,
            backgroundColor: Colors.white,
            flex: 8,
            text: data.priority,
          ),
        ],
      );
    } else if (data.itemType == 4) {
      return Row(
        children: [
          ExpandedFrameText(
            backgroundColor: Colors.green.shade50,
            flex: 14,
            text: '',
          ),
          ExpandedFrameText(
            alignment: Alignment.center,
            backgroundColor: Colors.green.shade50,
            flex: 6,
            text: 'work_reporting_subtotal'.tr,
          ),
          ExpandedFrameText(
            alignment: Alignment.centerRight,
            backgroundColor: Colors.green.shade50,
            flex: 8,
            text: data.qty,
          ),
          for (var size in data.sizeData)
            ExpandedFrameText(
              alignment: Alignment.centerRight,
              backgroundColor: Colors.green.shade50,
              flex: 6,
              text: size,
            ),
          ExpandedFrameText(
            backgroundColor: Colors.green.shade50,
            flex: 24,
            text: '',
          ),
        ],
      );
    } else {
      return Row(
        children: [
          ExpandedFrameText(
            backgroundColor: Colors.orange.shade50,
            flex: 14,
            text: '',
          ),
          ExpandedFrameText(
            alignment: Alignment.center,
            backgroundColor: Colors.orange.shade50,
            flex: 6,
            text: 'dispatching_production_pre_fill_1pct'.tr,
          ),
          ExpandedFrameText(
            alignment: Alignment.centerRight,
            backgroundColor: Colors.orange.shade50,
            flex: 8,
            text: data.qty,
          ),
          for (var size in data.sizeData)
            ExpandedFrameText(
              alignment: Alignment.centerRight,
              backgroundColor: Colors.orange.shade50,
              flex: 6,
              text: size,
            ),
          ExpandedFrameText(
            backgroundColor: Colors.orange.shade50,
            flex: 24,
            text: '',
          ),
        ],
      );
    }
  }
}
