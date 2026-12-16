import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/route.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';

void changeBaseUrlDialog() {
  var mesList = BaseUrl.values.where((v) => v.type == 'MES').toList();
  var sapList = BaseUrl.values.where((v) => v.type == 'SAP').toList();
  var webBuilderList =
      BaseUrl.values.where((v) => v.type == 'Web Builder').toList();
  var initMes = mesList.indexWhere((v) => v.value == mesBaseUrl);
  var initSap = sapList.indexWhere((v) => v.value == sapBaseUrl);
  var initWebBuilder =
      webBuilderList.indexWhere((v) => v.value == webBuilderBaseUrl);
  var mes = mesList[initMes].value;
  var sap = sapList[initSap].value;
  var webBuilder = webBuilderList[initWebBuilder].value;
  var mesScrollController = FixedExtentScrollController(
    initialItem: initMes == -1 ? 0 : initMes,
  );
  var sapScrollController = FixedExtentScrollController(
    initialItem: initSap == -1 ? 0 : initSap,
  );
  var webBuilderScrollController = FixedExtentScrollController(
    initialItem: initWebBuilder == -1 ? 0 : initWebBuilder,
  );
  Get.dialog(
    PopScope(
      canPop: false,
      child: AlertDialog(
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SelectView(
                controller: mesScrollController,
                list: mesList.map((v) => v.displayName).toList(),
                select: (i) => mes = mesList[i].value,
                errorMsg: '',
                hint: 'MES BaseUrl :',
              ),
              SelectView(
                controller: sapScrollController,
                list: sapList.map((v) => v.displayName).toList(),
                select: (i) => sap = sapList[i].value,
                errorMsg: '',
                hint: 'SAP BaseUrl :',
              ),
              SelectView(
                controller: webBuilderScrollController,
                list: webBuilderList.map((v) => v.displayName).toList(),
                select: (i) => webBuilder = webBuilderList[i].value,
                errorMsg: '',
                hint: 'WebBuilder BaseUrl :',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (mes.isNotEmpty && sap.isNotEmpty && webBuilder.isNotEmpty) {
                mesBaseUrl = mes;
                sapBaseUrl = sap;
                webBuilderBaseUrl = webBuilder;
                spSave(spSaveMesBaseUrl, mes);
                spSave(spSaveSapBaseUrl, sap);
                spSave(spSaveWebBuilderBaseUrl, webBuilder);
                Get.offAllNamed(RouteConfig.login);
              } else {
                errorDialog(content: 'login_url_empty'.tr);
              }
            },
            child: Text('dialog_default_confirm'.tr),
          ),
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'dialog_default_back'.tr,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    ),
  );
}
