import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:web/web.dart' as web;


/// 飞书登录的 Web 平台实现（条件导入，非 Web 平台请见 `login_lark_web_helper_stub.dart`）
///
/// 使用说明：由 `LarkLoginWidget` 通过条件导入自动选择，业务代码无需直接引用；
/// Web 端会注册 `feishu-login-iframe` 视图工厂并用 iframe 承载飞书授权页。
class LarkWebHelper {

  /// 初始化 iframe 通讯：监听 `window.message` 并把消息转发给 [onMessage]，
  /// 同时注册 `feishu-login-iframe` 视图工厂供 `HtmlElementView` 使用
  static void initIframeWebListener(void Function(String) onMessage) {
    web.window.addEventListener(
      'message',
      ((web.Event e) {
        final msg = (e as web.MessageEvent).data.toString();
        onMessage(msg);
      }).toJS,
    );
    ui_web.platformViewRegistry.registerViewFactory(
      'feishu-login-iframe',
          (int viewId) {
        final iframe =
        web.document.createElement('iframe') as web.HTMLIFrameElement;
        iframe.src = 'feishu.html';
        iframe.style.border = 'none';
        iframe.style.width = '100%';
        iframe.style.height = '100%';
        return iframe;
      },
    );
  }

}
