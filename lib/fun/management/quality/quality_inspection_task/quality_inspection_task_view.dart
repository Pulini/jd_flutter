import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'quality_inspection_task_logic.dart';

class QualityInspectionTaskPage extends StatefulWidget {
  const QualityInspectionTaskPage({super.key});

  @override
  State<QualityInspectionTaskPage> createState() =>
      _QualityInspectionTaskPageState();
}

class _QualityInspectionTaskPageState extends State<QualityInspectionTaskPage> {
  final QualityInspectionTaskLogic logic =
      Get.put(QualityInspectionTaskLogic());
  late WebViewController webViewController;

  @override
  void initState() {
    super.initState();
    if (GetPlatform.isAndroid || GetPlatform.isIOS) {
      webViewController = WebViewController()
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
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      webViewController.loadRequest(logic.getWebUrl());
    });
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      actions: [
        IconButton(
          onPressed: () => webViewController.reload(),
          icon: const Icon(Icons.refresh),
        )
      ],
      body: GetPlatform.isAndroid
          ? WebViewWidget.fromPlatformCreationParams(
              params: AndroidWebViewWidgetCreationParams(
                controller: webViewController.platform,
                displayWithHybridComposition: true,
              ),
            )
          : GetPlatform.isIOS
              ? WebViewWidget(controller: webViewController)
              : Container(),
    );
  }

  @override
  void dispose() {
    Get.delete<QualityInspectionTaskLogic>();
    super.dispose();
  }
}
