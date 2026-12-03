import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/incoming_inspection_info.dart';
import 'package:jd_flutter/fun/warehouse/in/incoming_inspection/incoming_inspection_dialog.dart';
import 'package:jd_flutter/fun/warehouse/in/incoming_inspection/incoming_inspection_logic.dart';
import 'package:jd_flutter/fun/warehouse/in/incoming_inspection/incoming_inspection_state.dart';

import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/view_photo.dart';

/// 来料检验单-待检验页：拍照/上传照片并提交检验结果
///
/// 使用说明：作为独立路由打开；本地照片以 `File` 形式管理与上传，提交逻辑在 `IncomingInspectionLogic`。
class OrderWaitInspectionPage extends StatefulWidget {
  const OrderWaitInspectionPage({super.key});

  @override
  State<OrderWaitInspectionPage> createState() =>
      _OrderWaitInspectionPageState();
}

class _OrderWaitInspectionPageState extends State<OrderWaitInspectionPage> {
  final IncomingInspectionLogic logic = Get.find<IncomingInspectionLogic>();
  final IncomingInspectionState state =
      Get.find<IncomingInspectionLogic>().state;

  Widget _photoItem(File f) => _IncomingInspectionPhotoItem(f: f, state: state, logic: logic);

  Widget _addPhoto() => _IncomingInspectionAddPhoto(state: state);

  Container _materialItem(InspectionMaterielInfo item) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              Colors.blue.shade100,
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            textSpan(
                hint: 'incoming_inspection_order_material'.tr,
                hintColor: Colors.black54,
                text: '(${item.itemNumber}) ${item.itemName}'
                    .allowWordTruncation(),
                maxLines: 3),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                textSpan(
                  hint: 'incoming_inspection_order_order_no'.tr,
                  hintColor: Colors.black54,
                  text: item.billNo ?? '',
                  textColor: Colors.black54,
                ),
                Text(
                  '${item.auxQty.toShowString()} ${item.unitName}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black54,
                  ),
                )
              ],
            )
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: 'incoming_inspection_order_inspection'.tr,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 130,
            margin: const EdgeInsets.only(left: 8, right: 8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.blue, width: 2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Obx(() => ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (var f in state.inspectionPhotoList) _photoItem(f),
                    _addPhoto()
                  ],
                )),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                expandedTextSpan(
                  hint: 'incoming_inspection_order_suppler'.tr,
                  text: state.inspectionDetail?.supplier ?? '',
                  maxLines: 2,
                  textColor: Colors.red,
                ),
                textSpan(
                  hint: 'incoming_inspection_order_delivery_qty'.tr,
                  text:logic.getNumPageTotal(),
                  textColor: Colors.red,
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(left: 8, right: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.blue, width: 2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ListView.builder(
                padding: const EdgeInsets.all(5),
                itemCount: (state.inspectionDetail?.materielList ?? []).length,
                itemBuilder: (c, i) => _materialItem(
                    (state.inspectionDetail?.materielList ?? [])[i]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: textSpan(
              hint: 'incoming_inspection_order_application_info'.tr,
              text:
                  '${state.inspectionDetail?.billDate} ${state.inspectionDetail?.builder}',
              textColor: Colors.black54,
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: CombinationButton(
              text: 'incoming_inspection_order_submit_inspection'.tr,
              click: () {
                if (state.inspectionPhotoList.isEmpty) {
                  showSnackBar(message: 'incoming_inspection_order_no_photos_tips'.tr, isWarning: true);
                } else {
                  submitInspectionDialog(
                    submit: (w, r) => logic.submitInspection(
                      inspector: w.empCode ?? '',
                      results: r,
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    state.inspectionPhotoList.clear();
    super.dispose();
  }
}

/// 本地照片项（可预览/删除）
///
/// 使用说明：[f] 为本地文件，[state]/[logic] 用于联动刷新与删除。
class _IncomingInspectionPhotoItem extends StatefulWidget {
  final File f;
  final IncomingInspectionState state;
  final IncomingInspectionLogic logic;

  const _IncomingInspectionPhotoItem({
    required this.f,
    required this.state,
    required this.logic,
  });

  @override
  State<_IncomingInspectionPhotoItem> createState() =>
      _IncomingInspectionPhotoItemState();
}

class _IncomingInspectionPhotoItemState
    extends State<_IncomingInspectionPhotoItem> {

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        GestureDetector(
          onTap: () {
            Get.to(() => ViewFilePhoto(
                  photos: widget.state.inspectionPhotoList,
                ));
          },
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: AspectRatio(
              aspectRatio: 1 / 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: Hero(
                    tag: widget.f.path, child: Image.file(widget.f)),
              ),
            ),
          ),
        ),
        Positioned(
          right: 0,
          top: 0,
          child: IconButton(
            onPressed: () => widget.logic.deleteInspectionPhoto(widget.f),
            icon: const Icon(
              Icons.cancel_outlined,
              color: Colors.red,
              size: 35,
            ),
          ),
        )
      ],
    );
  }
}

/// 添加照片按钮（点击走 `takePhoto` 拍照/选图）
///
/// 使用说明：[state] 用于把新照片写入当前检验单。
class _IncomingInspectionAddPhoto extends StatelessWidget {
  final IncomingInspectionState state;

  const _IncomingInspectionAddPhoto({required this.state});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(7),
      child: AspectRatio(
        aspectRatio: 1 / 1,
        child: GestureDetector(
          onTap: () => takePhoto(
            callback: (f) => state.inspectionPhotoList.add(f),
            title: 'incoming_inspection_order_inspection_site_photos'.tr,
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.blue.shade100, Colors.green.shade100],
              ),
            ),
            child: const Icon(
              Icons.add_a_photo_outlined,
              color: Colors.blue,
              size: 80,
            ),
          ),
        ),
      ),
    );
  }
}
