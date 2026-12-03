import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/material_label_scan_info.dart';
import 'package:jd_flutter/route.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';
import 'package:jd_flutter/widget/scanner.dart';
import 'package:rotated_corner_decoration/rotated_corner_decoration.dart';

import 'material_label_scan_logic.dart';

/// 物料标签扫描页：扫描物料标签并累加数量
///
/// 使用说明：作为独立路由打开；可进入明细页查看已扫物料。
class MaterialLabelScanPage extends StatefulWidget {
  const MaterialLabelScanPage({super.key});

  @override
  State<MaterialLabelScanPage> createState() => _MaterialLabelScanPageState();
}

/// 物料标签扫描页状态：维护扫描列表与明细跳转
class _MaterialLabelScanPageState extends State<MaterialLabelScanPage> {
  final logic = Get.put(MaterialLabelScanLogic());
  final state = Get.find<MaterialLabelScanLogic>().state;

  var hintStyle = const TextStyle(color: Colors.black);
  var textStyle = TextStyle(color: Colors.blue.shade900);

  //日期选择器的控制器
  var startDate = DatePickerController(
    buttonName: 'material_label_scan_start_time'.tr,
    PickerType.startDate,
    saveKey: '${RouteConfig.materialLabelScan.name}${PickerType.startDate}',
  );

  //日期选择器的控制器
  var endDate = DatePickerController(
    buttonName: 'material_label_scan_end_time'.tr,
    PickerType.endDate,
    saveKey: '${RouteConfig.materialLabelScan.name}${PickerType.endDate}',
  );

  //工厂仓库
  var factoryWarehouse = LinkOptionsPickerController(
    hasAll: false,
    PickerType.sapFactoryWarehouse,
    saveKey:
        '${RouteConfig.materialLabelScan.name}${PickerType.sapFactoryWarehouse}',
    buttonName: 'material_label_scan_factory'.tr,
  );

  var controller = TextEditingController(); //工票
  var materialNumber = TextEditingController(); //物料代码

  Row _text(String hint, String? text1) {
    return Row(
      children: [
        Container(
          width: 90,
          margin: const EdgeInsets.only(right: 10),
          alignment: Alignment.centerRight,
          child: Text(hint, style: hintStyle),
        ),
        Expanded(
          child: Text(
            text1 ?? '',
            style: textStyle,
            maxLines: 1,
          ),
        ),
      ],
    );
  }

  Container _item1(MaterialLabelScanInfo data) {
    return Container(
      height: 95,
      margin: const EdgeInsets.only(right: 5, bottom: 10),
      padding: const EdgeInsets.only(left: 5, right: 5, top: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        gradient: LinearGradient(
          colors: [Colors.blue.shade200, Colors.white],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      foregroundDecoration: RotatedCornerDecoration.withColor(
        color: data.matReqStatus == 0 ? Colors.red : Colors.green,
        badgeCornerRadius: const Radius.circular(8),
        badgeSize: const Size(60, 60),
        textSpan: TextSpan(
          text: data.matReqStatus == 0
              ? 'material_label_scan_uncollected_materials'.tr
              : '',
          style: const TextStyle(
            fontSize: 14,
            color: Colors.white,
          ),
        ),
      ),
      child: InkWell(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _text('material_label_scan_number'.tr, data.workCardNo ?? ''),
            InkWell(
              child: _text('material_label_scan_processed'.tr,
                  '${data.proMaterialNumber ?? ''} ${data.proMaterialName ?? ''}'),
              onTap: () {
                showSnackBar(
                    message:
                        '${data.proMaterialNumber ?? ''} ${data.proMaterialName ?? ''}');
              },
            ),
            _text('material_label_scan_command'.tr, data.mtoNo ?? ''),
            _text('material_label_scan_time'.tr, data.noticeDate ?? ''),
          ],
        ),
        onTap: () {
          logic.queryDetail(
              workCardNo: data.workCardNo ?? '',
              materialID: data.proMaterialID ?? 0);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return pageBodyWithDrawer(
      title: 'material_label_scan_title'.tr,
      queryWidgets: [
        DatePicker(pickerController: startDate),
        DatePicker(pickerController: endDate),
        EditText(
          hint: 'material_label_scan_material_code'.tr,
          controller: materialNumber,
        ),
      ],
      query: () => logic.query(
          startDate: startDate.getDateFormatYMD(),
          endDate: endDate.getDateFormatYMD(),
          code: materialNumber.text.toString()),
      body: Obx(() => ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: state.dataList.length,
            itemBuilder: (context, index) => _item1(state.dataList[index]),
          )),
    );
  }

  void scan() {
    pdaScanner(scan: (code) {
      if (code.isNotEmpty) logic.queryDetail(workCardNo: code, materialID: 0);
    });
  }

  @override
  void initState() {
    scan();
    super.initState();
  }

  @override
  void dispose() {
    Get.delete<MaterialLabelScanLogic>();
    super.dispose();
  }
}
