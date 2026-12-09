import 'dart:convert';
import 'dart:core';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide FormData;
import 'package:jd_flutter/utils/dio_manager.dart';
import 'package:jd_flutter/utils/printer/online_print_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'custom_widget.dart';
import 'dialogs.dart';
import 'webview_file_chooser.dart';

/// 内嵌 H5 页面（WebView），可选设备授权校验
///
/// 使用说明：
/// - 移动端（Android/iOS）用 WebView 内嵌展示；桌面端会直接跳出 App 用系统浏览器打开；
/// - [needCheckAuthorize] 为 true 时，加载前先以设备号调用授权校验接口（`webApiCheckAuthorize`），
///   校验通过才加载页面；移动端会先清缓存再加载，避免命中旧授权页；
/// - [fileId] 用于标识当前文件（如附件 id），[title] 为 AppBar 标题。
///
/// 示例：
/// ```dart
/// Get.to(() => WebPage(title: '检验标准', url: fileUrl, fileId: '123'));
/// ```
class WebPage extends StatelessWidget {
  /// 创建内嵌 H5 页面
  WebPage({
    super.key,
    this.title = '',
    this.fileId = '',
    this.needCheckAuthorize = false,
    required this.url,
  });

  /// 页面地址（http/https）
  final String url;

  /// AppBar 标题
  final String title;

  /// 关联文件 id（业务标识）
  final String fileId;

  /// 是否需要先做设备授权校验，默认 false
  final bool needCheckAuthorize;

  final webViewController = WebViewController();

  void checkAuthorize() {
    httpPost(
      loading: 'web_page_querying_authorization'.tr,
      method: webApiCheckAuthorize,
      params: {'androidID': getDeviceID()},
    ).then((response) {
      if (response.resultCode == resultSuccess) {
        if (GetPlatform.isAndroid || GetPlatform.isIOS) {
          webViewController.clearCache();
          webViewController.loadRequest(Uri.parse(url));
        } else {
          Get.back();
          goLaunch(Uri.parse(url));
        }
      } else {
        if (response.data == '0') {
          reasonInputPopup(
            title: [
              Center(
                child: Text(
                  'web_page_authorization_application'.tr,
                  style: const TextStyle(fontSize: 20, color: Colors.white),
                ),
              )
            ],
            hintText: 'web_page_authorization_hint'.tr,
            isCanCancel: true,
            confirm: applyAuthorization,
            cancel: () => Get.back(),
          );
        } else {
          errorDialog(
              content: response.message ?? 'web_page_query_failed'.tr, back: () => Get.back());
        }
      }
    });
  }

  void applyAuthorization(String reason) {
    httpPost(
      loading: 'web_page_submitting_authorization'.tr,
      method: webApiAuthorizedApplication,
      body: {
        'Reason': reason,
        'RequestUser': userInfo?.userID,
        'EmpNumber': userInfo?.number,
        'EmpName': userInfo?.name,
        'Code': getDeviceID(),
        'RequestMachineName': getDeviceName(),
        'RequestNotes': '',
      },
    ).then(
      (response) {
        if (response.resultCode == resultSuccess) {
          successDialog(content: response.message, back: () => Get.back());
        } else {
          errorDialog(content: response.message ?? 'web_page_authorization_failed'.tr);
        }
      },
    );
  }

  void addInstructionsLog(String fileItemId) {
    if (fileItemId.isEmpty) return;
    httpPost(
      method: webApiInstructionsLog,
      params: {
        'ItemID': fileItemId,
        'UserID': userInfo?.userID,
      },
    ).then((response) {
      showSnackBar(
        message: response.message ?? '',
        isWarning: response.resultCode == resultError,
      );
    });
  }

  // 直接加载URL，保持原始URL不变
  void _loadUrl(String urlString) {
    // 对于包含%u的特殊URL，使用特殊方式加载以避免WebView自动编码
    if (urlString.contains('%u')) {
      // 使用HTML和JavaScript直接加载，避免WebView对URL进行编码
      webViewController.loadHtmlString(_generateHtmlForUrl(urlString));
    } else {
      // 普通URL直接加载
      webViewController.loadRequest(Uri.parse(urlString));
    }
  }

  String _generateHtmlForUrl(String urlString) {
    // 使用iframe加载URL
    return '''
  <!DOCTYPE html>
  <html>
  <head>
      <meta charset="UTF-8">
      <style>
        body, html {
          margin: 0;
          padding: 0;
          height: 100%;
          overflow: hidden;
        }
        iframe {
          border: none;
          width: 100%;
          height: 100%;
        }
      </style>
  </head>
  <body>
      <iframe src="$urlString"></iframe>
  </body>
  </html>
  ''';
  }

  @override
  Widget build(BuildContext context) {
    if (GetPlatform.isAndroid || GetPlatform.isIOS) {
      // H5 里的 <input type="file"> 需要注册文件选择回调，否则点击无反应
      attachWebViewFileChooser(webViewController);
      webViewController
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.transparent)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (String url) {
              debugPrint('onPageStarted------$url');
              loadingShow('report_view_instruction_loading'.tr);
            },
            onPageFinished: (String url) async {
              debugPrint('onPageFinished------$url');
              loadingDismiss();
              addInstructionsLog(fileId);
            },
            onHttpError: (HttpResponseError error) {
              debugPrint('onHttpError------${error.response?.statusCode}');
              debugPrint('onHttpError URL------${error.response?.uri}');
              loadingDismiss();
            },
            onWebResourceError: (WebResourceError error) {
              debugPrint('onWebResourceError------${error.description}');
              debugPrint('onWebResourceError Type------${error.errorType}');
              debugPrint('onWebResourceError URL------${error.url}');
              loadingDismiss();
            },
          ),
        );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (needCheckAuthorize) {
        checkAuthorize();
      } else {
        webViewController.clearCache().then((_) => _loadUrl(url));
      }
    });
    return Container(
      decoration: backgroundColor(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(title),
        ),
        body: GetPlatform.isAndroid
            ? WebViewWidget.fromPlatformCreationParams(
                params: AndroidWebViewWidgetCreationParams(
                  controller: webViewController.platform,
                  displayWithHybridComposition: true,
                ),
              )
            : GetPlatform.isIOS
                ? WebViewWidget(controller: webViewController)
                : null,
      ),
    );
  }
}

/// 托盘任务列表打印页（服务端返回 HTML → 渲染 → 转图片 → A4 打印）
///
/// 使用说明：
/// - 作为独立路由打开，需传入二维列表 [palletTaskList]，取每行的最后一个元素作为托盘号拼给服务端；
/// - 进入后自动请求 `getPalletListHTML`，加载期间显示 loading，失败弹错误框；
/// - 渲染完成后顶部出现打印按钮（本机打印 / 网络打印），纸张内容来自 `PdfPrintReview`。
///
/// 示例：
/// ```dart
/// Get.to(() => WebPrinter(palletTaskList: taskRows));
/// ```
class WebPrinter extends StatefulWidget {
  /// 创建托盘打印页
  const WebPrinter({
    super.key,
    required this.palletTaskList,
  });

  /// 托盘任务列表（二维），每行最后一个元素视为托盘号
  final List<List> palletTaskList;

  @override
  State<WebPrinter> createState() => _WebPrinterState();
}

class _WebPrinterState extends State<WebPrinter> {
  final webViewController = WebViewController();
  var a4PaperByteList = <Uint8List>[];
  var ready = false.obs;

  void runTask() {

    var dio = Dio()
      ..interceptors.add(DioManager.simpleInterceptors);

    loadingShow('widget_generating_material_preview'.tr);
    ready.value = false;
    dio.post(
      isTestUrl()
          ? 'http://192.168.99.103:9095/m'
          : 'https://erp.goldemperor.com:9051/m',
      queryParameters: {
        'xwl': 'public/interfaces/app/getPalletListHTML',
        'palletNumber': widget.palletTaskList
            .map((v) => v.last.toString())
            .toList()
            .toString(),
        'userName':userInfo?.name,
      },
    ).then((response) {
      loadingDismiss();
      if (jsonDecode(response.data)['successed']) {
        var bytes = jsonDecode(response.data)['blob'];
        Uint8List uint8List = Uint8List.fromList(bytes.cast<int>());
        a4PaperByteList.add(uint8List);
        ready.value = true;
        webViewController.loadHtmlString(jsonDecode(response.data)['data']);
      } else {
        errorDialog(content: response.data['message']);
      }
    });
/*
    ready.value = false;
    for (var task in widget.palletTaskList) {
      (task.first as Future<List<pw.Widget>>).then((pdfWidgets) async {
        var pdf = pw.Document();
        for (var widget in pdfWidgets) {
          pdf.addPage(pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(0),
            build: (c) => widget,
          ));
        }
        a4PaperByteList.add(await pdf.save());
      });
    }
    ready.value = true;
*/
  }

  @override
  void initState() {
    if (GetPlatform.isAndroid || GetPlatform.isIOS) {
      // H5 里的 <input type="file"> 需要注册文件选择回调，否则点击无反应
      attachWebViewFileChooser(webViewController);
      webViewController
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.transparent)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (String url) {
              debugPrint('onPageStarted------$url');
              loadingShow('report_view_instruction_loading'.tr);
            },
            onPageFinished: (String url) {
              debugPrint('onPageFinished------$url');
              loadingDismiss();
            },
            onHttpError: (HttpResponseError error) {
              debugPrint('onHttpError------${error.response?.statusCode}');
              debugPrint('onHttpError URL------${error.response?.uri}');
              loadingDismiss();
            },
            onWebResourceError: (WebResourceError error) {
              debugPrint('onWebResourceError------${error.description}');
              debugPrint('onWebResourceError Type------${error.errorType}');
              debugPrint('onWebResourceError URL------${error.url}');
              loadingDismiss();
            },
          ),
        );
      WidgetsBinding.instance.addPostFrameCallback((_) => runTask());
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: backgroundColor(),
      child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              title: Text('widget_print_list_preview'.tr),
              actions: [
                Obx(() => ready.value
                    ? IconButton(
                        onPressed: () => onLinePrintDialog(
                          a4PaperByteList,
                          PrintType.pdf,
                        ),
                        icon: const Icon(Icons.print, color: Colors.blueAccent),
                      )
                    : const CircularProgressIndicator(),
                ),
              ],
            ),
        body: GetPlatform.isAndroid
            ? WebViewWidget.fromPlatformCreationParams(
                params: AndroidWebViewWidgetCreationParams(
                  controller: webViewController.platform,
                  displayWithHybridComposition: true,
                ),
              )
            : GetPlatform.isIOS
                ? WebViewWidget(controller: webViewController)
                : null,
          ),
    );
  }
}


/// 网络打印页（托盘号列表 → 服务端 HTML → 渲染成图片后网络打印）
///
/// 使用说明：
/// - 作为独立路由打开，[palletList] 为托盘号字符串列表，整份列表作为 `palletNumber` 提交；
/// - 与 [WebPrinter] 的差异：本类直接把服务端返回的 HTML 用 WebView 渲染并取字节，用于网络打印机；
/// - 加载失败会弹错误框（错误信息取服务端 `message`）。
///
/// 示例：
/// ```dart
/// Get.to(() => OnLinePrinter(palletList: ['P001', 'P002']));
/// ```
class OnLinePrinter extends StatefulWidget {
  /// 创建网络打印页
  const OnLinePrinter({
    super.key,
    required this.palletList,
  });

  /// 需要打印的托盘号列表
  final List<String> palletList;

  @override
  State<OnLinePrinter> createState() => _OnLinePrinter();
}

class _OnLinePrinter extends State<OnLinePrinter> {
  final webViewController = WebViewController();
  var a4PaperByteList = <Uint8List>[];
  var ready = false.obs;

  void runTask() {
    var dio = Dio()
      ..interceptors.add(DioManager.simpleInterceptors);

    loadingShow('widget_generating_material_preview'.tr);
    ready.value = false;
    dio.post(
      isTestUrl()
          ? 'http://192.168.99.103:9095/m'
          : 'https://erp.goldemperor.com:9051/m',
      queryParameters: {
        'xwl': 'public/interfaces/app/getPalletListHTML',
        'palletNumber': widget.palletList.toString(),
        'userName':userInfo?.name,
      },
    ).then((response) {
      loadingDismiss();
      if (jsonDecode(response.data)['successed']) {
        var bytes = jsonDecode(response.data)['blob'];
        Uint8List uint8List = Uint8List.fromList(bytes.cast<int>());
        a4PaperByteList.add(uint8List);
        ready.value = true;
        webViewController.loadHtmlString(jsonDecode(response.data)['data']);
      } else {
        errorDialog(content: response.data['message']);
      }
    });
  }

  @override
  void initState() {
    if (GetPlatform.isAndroid || GetPlatform.isIOS) {
      // H5 里的 <input type="file"> 需要注册文件选择回调，否则点击无反应
      attachWebViewFileChooser(webViewController);
      webViewController
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.transparent)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (String url) {
              debugPrint('onPageStarted------$url');
              loadingShow('report_view_instruction_loading'.tr);
            },
            onPageFinished: (String url) {
              debugPrint('onPageFinished------$url');
              loadingDismiss();
            },
            onHttpError: (HttpResponseError error) {
              debugPrint('onHttpError------${error.response?.statusCode}');
              debugPrint('onHttpError URL------${error.response?.uri}');
              loadingDismiss();
            },
            onWebResourceError: (WebResourceError error) {
              debugPrint('onWebResourceError------${error.description}');
              debugPrint('onWebResourceError Type------${error.errorType}');
              debugPrint('onWebResourceError URL------${error.url}');
              loadingDismiss();
            },
          ),
        );
      WidgetsBinding.instance.addPostFrameCallback((_) => runTask());
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: backgroundColor(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text('widget_print_list_preview'.tr),
          actions: [
            Obx(() => ready.value
                ? IconButton(
              onPressed: () => onLinePrintDialog(
                a4PaperByteList,
                PrintType.pdf,
              ),
              icon: const Icon(Icons.print, color: Colors.blueAccent),
            )
                : const CircularProgressIndicator(),
            ),
          ],
        ),
        body: GetPlatform.isAndroid
            ? WebViewWidget.fromPlatformCreationParams(
          params: AndroidWebViewWidgetCreationParams(
            controller: webViewController.platform,
            displayWithHybridComposition: true,
          ),
        )
            : GetPlatform.isIOS
            ? WebViewWidget(controller: webViewController)
            : null,
      ),
    );
  }
}


/// A4 纸张打印预览列表页（纵向滚动展示多页纸）
///
/// 使用说明：
/// - [paperList] 每一项为一页已渲染好的纸张控件，页面按列表纵向排列并带底部间距；
/// - 仅做展示，不包含打印按钮，需要打印请在外部/父页面触发。
///
/// 示例：
/// ```dart
/// Get.to(() => PdfPrintReview(paperList: pages));
/// ```
class PdfPrintReview extends StatelessWidget {
  /// 创建 A4 打印预览页
  const PdfPrintReview({
    super.key,
    required this.paperList,
  });

  /// 纸张内容列表，每项为一页
  final List<Widget> paperList;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: backgroundColor(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text('widget_a4_print_preview'.tr),
        ),
        body: ListView.builder(
          padding: const EdgeInsets.all(10),
          itemCount: paperList.length,
          itemBuilder: (c, i) => Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: paperList[i],
          ),
        ),
      ),
    );
  }
}
