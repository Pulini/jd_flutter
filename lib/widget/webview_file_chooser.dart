import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// 为 Android WebView 注册 H5 文件选择回调（对应原生 `WebChromeClient.onShowFileChooser`）
///
/// 使用说明：
/// - H5 里的 `<input type="file">` 在 Android 上**必须**注册该回调，否则点击后不会有任何反应
///   （无报错、无弹窗，表现为“点了没效果”）；
/// - 仅对 Android 生效（走 WebChromeClient）；iOS 的 `webview_flutter_wkwebview` 目前未实现
///   `WKUIDelegate.runOpenPanel`，因此本方法在 iOS 上是空操作，H5 的文件上传在 iOS 仍不可用；
/// - 当前实现基于 [ImagePicker]，只处理图片类型（`accept` 为空或含 `image/*`）；
///   需要上传 PDF/Excel 等任意文件时，把取文件的部分换成 `file_picker` 的 `pickFiles` 即可，
///   其余逻辑（模式判断、URI 转换）不用改；
/// - 返回给 WebView 的是 `file://` URI 列表，`null`/取消时返回空列表，WebView 会当作用户取消。
///
/// 示例：
/// ```dart
/// webViewController = WebViewController()
///   ..setJavaScriptMode(JavaScriptMode.unrestricted);
/// attachWebViewFileChooser(webViewController);
/// ```
Future<void> attachWebViewFileChooser(WebViewController controller) async {
  if (!GetPlatform.isAndroid) return;
  final platform = controller.platform;
  if (platform is! AndroidWebViewController) return;
  // 幂等保护：同一个 controller 重复注册只生效一次（页面 build 中调用也不会重复下发）
  if (!_attachedControllers.add(controller)) return;

  await platform.setOnShowFileSelector((params) async {
    debugPrint('onShowFileChooser--> mode:${params.mode} '
        'accept:${params.acceptTypes} capture:${params.isCaptureEnabled}');

    if (!_isImageAccept(params.acceptTypes)) {
      debugPrint('onShowFileChooser--> 暂不支持的文件类型: ${params.acceptTypes}');
      return <String>[];
    }
    return _pickImages(
      allowMultiple: params.mode == FileSelectorMode.openMultiple,
      preferCamera: params.isCaptureEnabled,
    );
  });
}

/// 已注册过文件选择回调的控制器，避免重复下发
final Set<WebViewController> _attachedControllers = <WebViewController>{};

/// 判断 H5 的文件类型限制是否属于图片（accept 为空时按图片处理）
bool _isImageAccept(List<String> acceptTypes) {
  if (acceptTypes.isEmpty) return true;
  return acceptTypes.any((type) {
    final t = type.toLowerCase();
    return t == 'image/*' ||
        t.startsWith('image/') ||
        t.endsWith('.jpg') ||
        t.endsWith('.jpeg') ||
        t.endsWith('.png') ||
        t.endsWith('.gif') ||
        t.endsWith('.webp') ||
        t.endsWith('.bmp') ||
        t.endsWith('.heic');
  });
}

/// 调用系统相册/相机取图并转换为 WebView 可用的 `file://` URI 列表
///
/// [allowMultiple] 是否多选；[preferCamera] 是否优先打开相机（`capture` 属性）。
Future<List<String>> _pickImages({
  required bool allowMultiple,
  required bool preferCamera,
}) async {
  final picker = ImagePicker();
  try {
    if (allowMultiple) {
      final files = await picker.pickMultiImage(imageQuality: 85);
      return files.map((f) => Uri.file(f.path).toString()).toList();
    }
    final file = await picker.pickImage(
      source: preferCamera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 85,
    );
    return file == null ? <String>[] : [Uri.file(file.path).toString()];
  } catch (e) {
    debugPrint('onShowFileChooser--> 取图失败: $e');
    return <String>[];
  }
}
