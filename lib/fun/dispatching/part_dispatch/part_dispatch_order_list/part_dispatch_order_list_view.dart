import 'package:cached_network_image/cached_network_image.dart';
import 'package:card_swiper/card_swiper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/part_dispatch_label_manage_info.dart';
import 'package:jd_flutter/fun/warehouse/manage/part_label_manage/part_dispatch_label_manage_dialog.dart';
import 'package:jd_flutter/route.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';
import 'package:jd_flutter/widget/scanner.dart';
import 'package:jd_flutter/widget/switch_button_widget.dart';
import 'package:jd_flutter/widget/view_photo.dart';
import 'package:rotated_corner_decoration/rotated_corner_decoration.dart';

import 'part_dispatch_order_list_logic.dart';
import 'part_dispatch_order_list_state.dart';

/// 零件派工单列表页：查询派工单并管理标签
///
/// 使用说明：作为独立路由打开；可进入创建标签页。
class PartDispatchLabelManagePage extends StatefulWidget {
  const PartDispatchLabelManagePage({super.key});

  @override
  State<PartDispatchLabelManagePage> createState() =>
      _PartDispatchLabelManagePageState();
}

class _PartDispatchLabelManagePageState
    extends State<PartDispatchLabelManagePage> {
  final PartDispatchLabelManageLogic logic =
      Get.put(PartDispatchLabelManageLogic());
  final PartDispatchLabelManageState state =
      Get.find<PartDispatchLabelManageLogic>().state;

  //日期选择器的控制器
  var dpcStartDate = DatePickerController(
    PickerType.startDate,
    saveKey:
        '${RouteConfig.partDispatchLabelManage.name}${PickerType.startDate}',
  );

  //日期选择器的控制器
  var dpcEndDate = DatePickerController(
    PickerType.endDate,
    saveKey: '${RouteConfig.partDispatchLabelManage.name}${PickerType.endDate}',
  );

  // var tecInstruction = TextEditingController(text: 'PNS26312586-01');
  var tecInstruction = TextEditingController();

  void _query({String? code}) {
    logic.queryInstruction(
      code: code,
      productName: tecInstruction.text,
      startTime: dpcStartDate.getDateFormatYMD(),
      endTime: dpcEndDate.getDateFormatYMD(),
      show: (batchGroups) => selectInstructionsDialog(
        batchGroups: batchGroups,
        selected: (list, isSingleInstruction) =>
            logic.queryOrderDetail(list, isSingleInstruction),
      ),
    );
  }
  @override
  void initState() {
    pdaScanner(scan: (code)=>_query(code: code));
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBodyWithDrawer(
      popTitle: 'part_dispatch_order_exit_tips'.tr,
      actions: [
        Obx(() => state.partList.isNotEmpty &&
                state.partList.where((v) => v.isSelected.value).length == 1
            ? CombinationButton(
                text: 'part_dispatch_order_view_detail'.tr,
                combination: Combination.left,
                click: () => viewPartDetailDialog(
                  state.partList.firstWhere((v) => v.isSelected.value),
                ),
              )
            : Container()),
        Obx(() => state.partList.isNotEmpty &&
                state.partList.any((v) => v.isSelected.value)
            ? CombinationButton(
                text: 'part_dispatch_order_generate_label'.tr,
                combination:
                    state.partList.where((v) => v.isSelected.value).length == 1
                        ? Combination.right
                        : Combination.intact,
                click: () => logic.toCreateLabel(() => _query()),
              )
            : Container()),
      ],
      queryWidgets: [
        Container(
          margin: const EdgeInsets.all(5),
          height: 40,
          child: TextField(
            controller: tecInstruction,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.only(left: 10, right: 10),
              filled: true,
              fillColor: Colors.grey[300],
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: const BorderSide(color: Colors.transparent),
              ),
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(20)),
              ),
              labelText: 'part_dispatch_order_input_type_body'.tr,
              labelStyle: const TextStyle(color: Colors.black54),
              prefixIcon: IconButton(
                onPressed: () => scannerDialog(detect: (c) => _query(code: c)),
                icon: const Icon(Icons.qr_code_scanner, color: Colors.blue),
              ),
              suffixIcon: IconButton(
                icon: const Icon(Icons.close, color: Colors.grey),
                onPressed: () => tecInstruction.clear(),
              ),
            ),
          ),
        ),
        Obx(() => EditText(
              hint: 'part_dispatch_order_input_batch_number'.tr,
              onChanged: (v) => state.queryBatchNo.value = v,
              initStr: state.queryBatchNo.value,
            )),
        DatePicker(pickerController: dpcStartDate),
        DatePicker(pickerController: dpcEndDate),
        Obx(() => SwitchButton(
              onChanged: (isSelect) => state.isSelectedClosed.value = isSelect,
              name: 'part_dispatch_order_show_closed'.tr,
              value: state.isSelectedClosed.value,
            )),
      ],
      query: () => _query(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 100,
            padding: const EdgeInsets.all(5),
            margin: const EdgeInsets.only(left: 5, right: 5, bottom: 5),
            decoration: BoxDecoration(
              border: Border.all(width: 2, color: Colors.black),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Obx(() => Column(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          textSpan(
                              hint: 'part_dispatch_order_dispatch_order_no'.tr,
                              text: state.orderNo.value),
                          textSpan(
                              hint: 'part_dispatch_order_instruction'.tr,
                              text: state.instructions.value),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              textSpan(
                                  hint: 'part_dispatch_order_type_body'.tr,
                                  text: state.typeBody.value),
                              textSpan(
                                  hint: 'part_dispatch_order_batch_number'.tr,
                                  text: state.dispatchBatchNo.value),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              textSpan(
                                  hint: 'part_dispatch_order_size'.tr,
                                  text: state.sizeListText.value),
                              Text(
                                state.total.value,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      )),
                ),
                const SizedBox(width: 5),
                AspectRatio(
                  aspectRatio: 2 / 1,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black, width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: Obx(() => Swiper(
                            itemBuilder: (c, i) => _PartDispatchOrderImageItem(
                              index: i,
                              productUrlList: state.productUrlList,
                            ),
                            itemCount: state.productUrlList.length,
                            pagination: const SwiperPagination(),
                          )),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Obx(() => GridView.builder(
                  itemCount: state.partList.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    childAspectRatio: 7 / 5,
                  ),
                  itemBuilder: (c, i) =>
                      _PartDispatchOrderPartGridItem(data: state.partList[i]),
                )),
          )
        ],
      ),
    );
  }

  @override
  void dispose() {
    Get.delete<PartDispatchLabelManageLogic>();
    super.dispose();
  }
}

/// 派工单图片项（展示零件/鞋型图片）
class _PartDispatchOrderImageItem extends StatelessWidget {
  final int index;
  final RxList<String> productUrlList;

  const _PartDispatchOrderImageItem({
    required this.index,
    required this.productUrlList,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.to(() => ViewNetPhoto(photos: productUrlList)),
      child: Hero(
        tag:productUrlList[index],
        child: CachedNetworkImage(
          imageUrl:productUrlList[index],
          fit: BoxFit.cover,
          errorWidget: (ctx, err, st) => Image.asset(
            'assets/images/ic_logo.png',
            color: Colors.blue,
          ),
        ),
      ),
    );
  }
}

/// 派工单零件栅格项（展示零件与数量）
class _PartDispatchOrderPartGridItem extends StatelessWidget {
  final PartDispatchOrderPartInfo data;

  const _PartDispatchOrderPartGridItem({required this.data});

  @override
  Widget build(BuildContext context) {
    var url = data.partPictureUrl();
    var errorImage = Image.asset(
      'assets/images/ic_logo.png',
      color: Colors.blue,
    );
    return GestureDetector(
      onTap: () => data.isSelected.value = !data.isSelected.value,
      child: Obx(() => Container(
            margin: const EdgeInsets.all(5),
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              border: Border.all(
                width: 2,
                color: data.isSelected.value ? Colors.blue : Colors.grey,
              ),
              borderRadius: BorderRadius.circular(10),
              color: data.isSelected.value
                  ? Colors.blue.shade100
                  : Colors.grey.shade100,
            ),
            foregroundDecoration: RotatedCornerDecoration.withColor(
              color: data.packTypeID == 478
                  ? Colors.deepOrange
                  : Colors.deepPurple,
              badgeCornerRadius: const Radius.circular(8),
              badgeSize: const Size(45, 45),
              textSpan: TextSpan(
                text: data.packTypeID == 478
                    ? 'part_dispatch_order_singe'.tr
                    : 'part_dispatch_order_mix'.tr,
                style: const TextStyle(fontSize: 14),
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AspectRatio(
                  aspectRatio: 2 / 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: url.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: url,
                            fit: BoxFit.cover,
                            errorWidget: (ctx, err, st) => errorImage,
                          )
                        : errorImage,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        data.materialName ?? '',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    Text(
                      '${data.remainingQty.toShowString()}/${data.dispatchQty.toShowString()}',
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    )
                  ],
                ),
              ],
            ),
          )),
    );
  }
}
