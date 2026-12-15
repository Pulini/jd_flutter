import 'package:get/get.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';

class QualityInspectionReportLogic extends GetxController {
  /// 获取品质检验任务单 H5 地址
  ///
  /// 使用说明：`code` 传登录 token、`lang` 传语言编码，两个参数均经过 [encodeUrlParam] 转义，
  /// 保证 token 中的特殊字符不会破坏 `#?code=..&lang=..` 的结构。
  Uri getWebUrl() {
    var base = isTestUrl()
        ? BaseUrl.baseUrlWebBuilderTest.value
        : BaseUrl.baseUrlWebBuilder.value;
    var webUrl = 'xwl=WB-ERP/QualityManagement/QualityInspectionDashboard';
    var token = 'code=${Uri.encodeComponent(userInfo!.token ?? '')}';
    var language = 'lang=${getLanguageCode()}';
    return Uri.parse('$base?$webUrl#?$token&$language');
  }
}
