import 'package:webview_flutter/webview_flutter.dart';

/// 给 WebView 注入「键盘弹起时把聚焦输入框滚动到可视区」的补丁脚本
///
/// 背景：
/// - Flutter 侧的 Scaffold（`pageBody`）默认 `resizeToAvoidBottomInset: true`，键盘弹起时 WebView
///   自身高度会被压缩，但 **WebView 内部的 Chromium 不一定把当前聚焦的 `<input>` 滚动到可视区**，
///   于是出现"输入框被键盘盖住"的现象；
/// - Flutter 没有 API 可以告知 Chromium 键盘状态，最可靠的做法是注入一段 JS，
///   在 `focusin` 与 `visualViewport.resize` 时调用 `scrollIntoView`。
///
/// 使用说明：
/// - 每次页面加载完成后都要重新注入（页面跳转/刷新会丢失脚本），因此建议在
///   `NavigationDelegate.onPageFinished` 里调用，Safari 式的前进后退同样会触发；
/// - 脚本带 `window.__jdKeyboardFixInstalled` 幂等标记，重复注入不会叠加监听；
/// - 只处理"滚动到可视区"，不改变 H5 的布局与样式，对 `position: fixed` 的底部按钮无效
///   （那类布局需要 H5 自己用 `visualViewport` 适配）。
///
/// 示例：
/// ```dart
/// NavigationDelegate(
///   onPageFinished: (url) async {
///     await enableWebViewKeyboardScroll(webViewController);
///   },
/// )
/// ```
Future<void> enableWebViewKeyboardScroll(WebViewController controller) async {
  try {
    await controller.runJavaScript(_keyboardScrollScript);
  } catch (_) {
    // 页面还在加载或已被销毁时忽略，下次 onPageFinished 会再注入
  }
}

/// 注入脚本：监听聚焦与键盘尺寸变化，把焦点元素滚动到可视区内
const String _keyboardScrollScript = r'''
(function () {
  if (window.__jdKeyboardFixInstalled) { return; }
  window.__jdKeyboardFixInstalled = true;

  function viewportHeight() {
    return window.visualViewport ? window.visualViewport.height : window.innerHeight;
  }

  function scrollIntoViewIfNeeded(el) {
    if (!el || !el.getBoundingClientRect) { return; }
    var rect = el.getBoundingClientRect();
    var limit = viewportHeight() - 24;
    if (rect.bottom > limit || rect.top < 0) {
      try {
        el.scrollIntoView({block: 'center', behavior: 'smooth'});
      } catch (e) {
        el.scrollIntoView();
      }
    }
  }

  document.addEventListener('focusin', function (e) {
    var el = e.target;
    // 键盘动画约 200~300ms，等待视口尺寸更新后再滚动
    setTimeout(function () { scrollIntoViewIfNeeded(el); }, 300);
    setTimeout(function () { scrollIntoViewIfNeeded(el); }, 600);
  });

  if (window.visualViewport) {
    window.visualViewport.addEventListener('resize', function () {
      scrollIntoViewIfNeeded(document.activeElement);
    });
  }

  window.addEventListener('orientationchange', function () {
    setTimeout(function () { scrollIntoViewIfNeeded(document.activeElement); }, 300);
  });
})();
''';
