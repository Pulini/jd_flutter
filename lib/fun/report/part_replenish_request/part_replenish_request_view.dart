import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_auto_size_text/flutter_auto_size_text.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/scanner.dart';

import 'package:jd_flutter/bean/http/response/part_replenish_request_info.dart';
import 'package:jd_flutter/widget/view_photo.dart';
import 'part_replenish_request_logic.dart';
import 'part_replenish_request_state.dart';

/// 零件补料申请页：查看零件余量并提交补料申请
///
/// 使用说明：作为独立路由打开；列表按零件分组，可展开查看尺寸明细与零件图片。
class PartReplenishRequestPage extends StatefulWidget {
  const PartReplenishRequestPage({super.key});

  @override
  State<PartReplenishRequestPage> createState() =>
      _PartReplenishRequestPageState();
}

class _PartReplenishRequestPageState extends State<PartReplenishRequestPage>
    with TickerProviderStateMixin {
  final PartReplenishRequestLogic logic = Get.put(PartReplenishRequestLogic());
  final PartReplenishRequestState state =
      Get.find<PartReplenishRequestLogic>().state;
  late var tabController = TabController(length: 2, vsync: this);
  var pageController = PageController();

  @override
  void initState() {
    pdaScanner(scan: (code) => logic.scanCode(code));
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      actions: [
        CombinationButton(
          text: 'report_part_replenish_pre_fill'.tr,
          combination: Combination.left,
          backgroundColor: Colors.orangeAccent,
          click: () {},
        ),
        CombinationButton(
          text: 'report_part_replenish_actual_fill'.tr,
          combination: Combination.right,
          backgroundColor: Colors.green,
          click: () {},
        ),
      ],
      body: Column(
        children: [
          TabBar(
            dividerColor: Colors.blueAccent,
            indicatorColor: Colors.blueAccent,
            labelColor: Colors.blueAccent,
            unselectedLabelColor: Colors.grey,
            overlayColor: WidgetStateProperty.all(Colors.transparent),
            controller: tabController,
            tabs: [
              Tab(text: 'report_part_replenish_part_table'.tr),
              Tab(text: 'report_part_replenish_replenish_table'.tr),
            ],
            onTap: (i) => pageController.jumpToPage(i),
          ),
          Expanded(
            child: PageView(
              controller: pageController,
              onPageChanged: (i) {
                tabController.animateTo(i);
              },
              scrollDirection: Axis.horizontal,
              children: [
                Obx(() => ListView.builder(
                      padding: const EdgeInsets.all(10),
                      itemCount: state.partList.length,
                      itemBuilder: (c, i) =>
                          _PartReplenishItem(data: state.partList[i]),
                    )),
                Obx(() => ListView.builder(
                      padding: const EdgeInsets.all(10),
                      itemCount:
                          state.partList.where((v) => v.hasSelect()).length,
                      itemBuilder: (c, i) => _PartReplenishSubItem(
                        part: state.partList
                            .where((v) => v.hasSelect())
                            .toList()[i],
                      ),
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    tabController.dispose();
    pageController.dispose();
    Get.delete<PartReplenishRequestLogic>();
    super.dispose();
  }
}

/// 零件补料分组项
///
/// 使用说明：[data] 为零件信息（含尺寸列表）。
class _PartReplenishItem extends StatelessWidget {
  final PartInfo data;
  const _PartReplenishItem({required this.data});

  @override
  Widget build(BuildContext context) {
    return Obx(() => Card(
          color: data.hasSelect()
              ? Colors.greenAccent.shade100
              : Colors.white,
          child: ExpansionTile(
            leading: _PartPicture(url: data.partPicture ?? '', width: 70, height: 70),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
            title: Text(
              data.partNumber ?? '',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: data.hasSelect() ? Colors.green : Colors.black87,
              ),
            ),
            subtitle: AutoSizeText(
              data.partName.allowWordTruncation(),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: data.hasSelect() ? Colors.green : Colors.black87,
              ),
              maxLines: 1,
              minFontSize: 8,
              maxFontSize: 18,
            ),
            children: [
              const Divider(indent: 10, endIndent: 10),
              for (var sizeItem in data.sizeList ?? <PartSizeInfo>[]) ...[
                _PartSizeItem(sizeItem: sizeItem),
                const Divider(indent: 15, endIndent: 15),
              ],
            ],
          ),
        ));
  }
}

/// 零件尺寸明细项
///
/// 使用说明：[sizeItem] 为单个尺寸的余量/申请量数据。
class _PartSizeItem extends StatelessWidget {
  final PartSizeInfo sizeItem;
  const _PartSizeItem({required this.sizeItem});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsGeometry.only(left: 20, right: 5),
      child: Row(
        children: [
          textSpan(hint: 'report_part_replenish_size_colon'.tr, text: '${sizeItem.size}'),
          const Spacer(),
          SizedBox(
            width: 150,
            child: Obx(() => NumberDecimalEditText(
                  controller: TextEditingController(
                    text: sizeItem.replenishRequest.value > 0
                        ? sizeItem.replenishRequest.value.toShowString()
                        : '',
                  ),
                  hint: 'report_part_replenish_replenish_qty'.tr,
                  onChanged: (d) => sizeItem.replenishRequest.value = d,
                )),
          ),
        ],
      ),
    );
  }
}

/// 补料申请子项（尺寸 + 申请量录入）
///
/// 使用说明：[part] 为所属零件信息。
class _PartReplenishSubItem extends StatelessWidget {
  final PartInfo part;
  const _PartReplenishSubItem({required this.part});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey, width: 2),
        gradient: LinearGradient(
          colors: [Colors.blue.shade50, Colors.white],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textSpan(
            hint: 'report_part_replenish_part_no'.tr,
            text: part.partNumber ?? '',
            hintColor: Colors.black54,
            textColor: Colors.black87,
          ),
          textSpan(
            hint: 'report_part_replenish_part_name'.tr,
            text: part.partName.allowWordTruncation(),
            maxLines: 2,
            hintColor: Colors.black54,
            textColor: Colors.black87,
          ),
          Center(
            child: _PartPicture(
              url: part.partPicture ?? '',
              width: MediaQuery.of(context).size.width * 0.88,
              height: MediaQuery.of(context).size.width * 0.88 / 2,
            ),
          ),
          Padding(
            padding: const EdgeInsetsGeometry.only(left: 10, top: 10, right: 10),
            child: Row(
              children: [
                ExpandedFrameText(
                  text: 'work_reporting_size'.tr,
                  textColor: Colors.white,
                  isBold: true,
                  alignment: Alignment.center,
                  backgroundColor: Colors.blue.shade300,
                ),
                ExpandedFrameText(
                  text: 'report_part_replenish_fill_qty'.tr,
                  textColor: Colors.white,
                  isBold: true,
                  alignment: Alignment.center,
                  backgroundColor: Colors.blue.shade300,
                ),
              ],
            ),
          ),
          for (var sizeItem in (part.sizeList ?? <PartSizeInfo>[])
              .where((v) => v.replenishRequest.value > 0))
            Padding(
              padding: const EdgeInsetsGeometry.only(left: 10, right: 10),
              child: Row(
                children: [
                  ExpandedFrameText(
                    text: '${sizeItem.size}',
                    alignment: Alignment.center,
                  ),
                  ExpandedFrameText(
                    text: sizeItem.replenishRequest.value.toShowString(),
                    alignment: Alignment.center,
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsetsGeometry.only(left: 10, right: 10, bottom: 10),
            child: Row(
              children: [
                ExpandedFrameText(
                  text: 'report_part_replenish_total_fill_qty'.tr,
                  textColor: Colors.white,
                  isBold: true,
                  backgroundColor: Colors.green.shade200,
                  alignment: Alignment.center,
                ),
                ExpandedFrameText(
                  text: (part.sizeList ?? <PartSizeInfo>[])
                      .where((v) => v.replenishRequest.value > 0)
                      .map((v) => v.replenishRequest.value)
                      .reduce((a, b) => a.add(b))
                      .toShowString(),
                  textColor: Colors.white,
                  isBold: true,
                  backgroundColor: Colors.green.shade200,
                  alignment: Alignment.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 零件图片展示项（固定尺寸的网络图）
///
/// 使用说明：[url] 图片地址；[width]/[height] 展示尺寸。
class _PartPicture extends StatelessWidget {
  final String url;
  final double width;
  final double height;

  const _PartPicture({
    required this.url,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.to(() => ViewNetPhoto(photos: [url])),
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          border: Border.all(
            color: Colors.blue.shade300,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(7),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: url.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: url,
                  width: width,
                  height: height,
                  fit: BoxFit.cover,
                  errorWidget: (ctx, err, st) => Image.asset(
                    'assets/images/ic_logo.png',
                    color: Colors.blue.shade200,
                  ),
                )
              : Image.asset(
                  'assets/images/ic_logo.png',
                  color: Colors.blue.shade200,
                ),
        ),
      ),
    );
  }
}
