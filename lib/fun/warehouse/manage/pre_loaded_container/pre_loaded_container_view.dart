import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/fun/warehouse/manage/pre_loaded_container/pre_loaded_container_state.dart';
import 'package:jd_flutter/route.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';
import 'package:jd_flutter/widget/ring_progress.dart';
import 'package:marquee/marquee.dart';

import 'pre_loaded_container_logic.dart';

/// 预装柜页：按物料/托盘核对预装柜信息
///
/// 使用说明：作为独立路由打开；物料与托盘信息以字符串形式展示。
class PreLoadedContainerPage extends StatefulWidget {
  const PreLoadedContainerPage({super.key});

  @override
  State<PreLoadedContainerPage> createState() => _PreLoadedContainerPageState();
}

class _PreLoadedContainerPageState extends State<PreLoadedContainerPage>
    with SingleTickerProviderStateMixin {
  final PreLoadedContainerLogic logic = Get.put(PreLoadedContainerLogic());
  final PreLoadedContainerState state =
      Get.find<PreLoadedContainerLogic>().state;
  var tecContainerNumber = TextEditingController();
  var dpcPlannedVesselSchedule = DatePickerController(
    PickerType.date,
    buttonName: '计划船期',
    lastDate: DateTime.now().add(const Duration(days: 30)),
    saveKey: '${RouteConfig.preLoadedContainer.name}${PickerType.date}',
  );
  late TabController tabController = TabController(length: 2, vsync: this);

  @override
  Widget build(BuildContext context) {
    return pageBodyWithBottomSheet(
      bottomSheet: [
        EditText(
          controller: tecContainerNumber,
          hint: '请输入货柜号',
        ),
        DatePicker(pickerController: dpcPlannedVesselSchedule),
      ],
      query: () => logic.queryPreLoadedContainer(
        containerNumber: tecContainerNumber.text,
        plannedVesselSchedule: dpcPlannedVesselSchedule.getDateFormatSapYMD(),
      ),
      body: Column(
        children: [
          TabBar(
            controller: tabController,
            dividerColor: Colors.blue,
            indicatorColor: Colors.blue,
            labelColor: Colors.blue,
            indicatorWeight: 5,
            labelPadding: const EdgeInsets.only(bottom: 10),
            unselectedLabelColor: Colors.grey,
            overlayColor: WidgetStateProperty.all(Colors.transparent),
            tabs: [
              Text('备料清单'),
              Text('已扫件'),
            ],
          ),
          Expanded(
            child: Obx(() => TabBarView(
                  controller: tabController,
                  children: [
                    ListView.builder(
                      padding: const EdgeInsets.all(5),
                      itemCount: state.materialList.length,
                      itemBuilder: (c, i) => _MaterialItem(
                        materialInfo: state.materialList[i],
                      ),
                    ),
                    ListView.builder(
                      padding: const EdgeInsets.all(5),
                      itemCount: state.palletList.length,
                      itemBuilder: (c, i) => _PalletItem(
                        palletInfo: state.palletList[i],
                      ),
                    ),
                  ],
                )),
          )
        ],
      ),
    );
  }

  @override
  void dispose() {
    Get.delete<PreLoadedContainerLogic>();
    tabController.dispose();
    super.dispose();
  }
}

/// 预装柜物料信息项
///
/// 使用说明：[materialInfo] 为物料描述文本。
class _MaterialItem extends StatelessWidget {
  const _MaterialItem({required this.materialInfo});

  final String materialInfo;

  @override
  Widget build(BuildContext context) {
    final titleStyle = TextStyle(
      fontWeight: FontWeight.bold,
      color: Colors.grey.shade600,
    );

    double progress = randomDouble(0, 1).toFixed(3);

    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey, width: 2),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(10),
          topRight: Radius.circular(50),
          bottomLeft: Radius.circular(10),
          bottomRight: Radius.circular(50),
        ),
        gradient: LinearGradient(
          colors: [Colors.blue.shade50, Colors.white],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('(011004741) ', style: titleStyle),
                      Expanded(
                        child: SizedBox(
                          height: 20,
                          child: Marquee(
                            text: materialInfo,
                            style: titleStyle,
                            scrollAxis: Axis.horizontal,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            pauseAfterRound: const Duration(seconds: 3),
                            startPadding: 10,
                            blankSpace: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      textSpan(hint: '指令：', isBold: false, text: 'JD123456789'),
                      Text('正单'),
                      Text('报关形式'),
                    ],
                  ),
                  textSpan(
                      hint: '库位：',
                      isBold: false,
                      text: 'A0-B1',
                      textColor: Colors.grey),
                  Row(
                    children: [
                      textSpan(
                          hint: '需备货：',
                          isBold: false,
                          text: '999.99',
                          textColor: Colors.grey),
                      const Spacer(),
                      textSpan(
                          hint: '已备货：',
                          isBold: false,
                          text: '888.88',
                          textColor: Colors.grey),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            RingProgress(
              value: progress,
              label: '${(progress.mul(100)).toShowString()}%',
              subLabel: '',
              size: 80,
              strokeWidth: 14,
              trackColor: const Color(0xFF0277BD).withValues(alpha: 0.12),
              progressColor:
                  progress == 1 ? Colors.green : const Color(0xFF039BE5),
              centerTextColor:
                  progress == 1 ? Colors.green : const Color(0xFF039BE5),
              subTextColor: const Color(0xFF607D8B),
            ),
          ],
        ),
      ),
    );
  }
}

/// 预装柜托盘信息项
///
/// 使用说明：[palletInfo] 为托盘描述文本。
class _PalletItem extends StatelessWidget {
  const _PalletItem({required this.palletInfo});

  final String palletInfo;

  @override
  Widget build(BuildContext context) {
    final titleStyle = TextStyle(
      fontWeight: FontWeight.bold,
      color: Colors.grey.shade600,
    );
    var subList = <Widget>[
      const _LabelItem(labelInfo: '26112600000011'),
      const _LabelItem(labelInfo: '26112600000012'),
      const _LabelItem(labelInfo: '26112600000013'),
      const _LabelItem(labelInfo: '26112600000014'),
    ];
    var noLabelMaterial = <Widget>[
      Container(
        height: 40,
        margin: const EdgeInsets.only(bottom: 5),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.blue, width: 2),
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          gradient: LinearGradient(
            colors: [Colors.blue.shade300, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: const Center(child: Icon(Icons.add)),
      )
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey, width: 2),
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        gradient: LinearGradient(
          colors: [Colors.blue.shade50, Colors.white],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Row(
              children: [
                Text(palletInfo, style: titleStyle),
                const Spacer(),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(
                    Icons.delete_forever,
                    color: Colors.red,
                  ),
                )
              ],
            ),
          ),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(left: 5, right: 5, bottom: 5),
            padding: const EdgeInsets.only(left: 5, right: 5, top: 5),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(10)),
              color: Colors.grey.shade300,
            ),
            child: Column(children: [...subList, ...noLabelMaterial]),
          ),
        ],
      ),
    );
  }
}

class _LabelItem extends StatelessWidget {
  const _LabelItem({required this.labelInfo});

  final String labelInfo;

  @override
  Widget build(BuildContext context) {
    var isSelected = true.obs;
    return Obx(() => Container(
          width: double.infinity,
          height: 40,
          margin: const EdgeInsets.only(bottom: 5),
          padding: const EdgeInsets.only(left: 5, right: 5),
          decoration: BoxDecoration(
            border: Border.all(
                color: isSelected.value ? Colors.green : Colors.grey, width: 2),
            borderRadius: const BorderRadius.all(Radius.circular(10)),
            gradient: LinearGradient(
              colors: [
                isSelected.value ? Colors.green.shade200 : Colors.blue.shade50,
                Colors.white
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(labelInfo),
                    Text('正单'),
                    Text('报关形式'),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (isSelected.value)
                const Icon(Icons.check_circle, color: Colors.green),
            ],
          ),
        ));
  }
}
