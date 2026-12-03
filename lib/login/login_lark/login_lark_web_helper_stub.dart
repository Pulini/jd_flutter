/// 飞书登录的非 Web 平台空实现（条件导入，Web 平台请见 `login_lark_web_helper_web.dart`）
///
/// 使用说明：Android/iOS 编译时走本文件，方法必须有同名同签名实现以保持接口一致；
/// 移动端使用 WebView 完成飞书授权，不需要 iframe 监听，因此这里是空实现。
class LarkWebHelper {
  /// 非 Web 平台空实现，不做任何处理，但必须与 Web 实现保持方法签名一致
  static void initIframeWebListener(void Function(String) onMessage) {}
}
