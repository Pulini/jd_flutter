import 'package:get/get.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';

class QualityInspectionTaskLogic extends GetxController {
  var baseUrl='https://erp.goldemperor.com:9051/';
  var testUrl='https://mestest.goldemperor.com:9096/';
  var webUrl = 'm?xwl=WB-ERP/QualityManagement/InspectionTaskOrder';

  /// 获取品质检验任务单 H5 地址
  ///
  /// 使用说明：`code` 传登录 token、`lang` 传语言编码，两个参数均经过 [encodeUrlParam] 转义，
  /// 保证 token 中的特殊字符不会破坏 `#?code=..&lang=..` 的结构。
  Uri getWebUrl() => Uri.parse(
      '${isTestUrl()?testUrl:baseUrl}$webUrl#?code=${Uri.encodeComponent(userInfo!.token??'')}&lang=${getLanguageCode()}');

  int getLanguageCode() {
    final code = Get.locale?.languageCode ?? language;
    return switch (code) {
      'zh' => 1001,
      'en' => 1004,
      'id' => 1007,
      'my' => 1008,
      _ => 1001,
    };
  }

}
