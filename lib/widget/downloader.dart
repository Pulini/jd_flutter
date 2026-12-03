import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:path_provider/path_provider.dart';

/// 文件下载器：创建即弹出下载进度弹窗，并自动开始下载到临时目录
///
/// 使用说明：
/// - 构造时就会 `showDialog` 展示进度（线性进度条 + 百分比），无需再手动调用 UI；
/// - 文件名取 [url] 最后一段，保存到系统临时目录（见 [getFileSavePath]）；
/// - 下载完成后自动关闭弹窗并回调 [completed]（参数为本地文件路径）；
/// - 弹窗内提供「安装 / 重新下载 / 取消」按钮；取消会通过 [cancel] 中断请求；
/// - 失败时按 DioException / Exception / Error 分别弹错误框。
///
/// 示例：
/// ```dart
/// Downloader(
///   url: apkUrl,
///   completed: (path) => installApk(path),
/// );
/// ```
class Downloader {
  /// 下载地址
  var url = '';

  /// 从 [url] 解析出的文件名
  late String fileName;

  /// 本地保存完整路径（构造后异步得出）
  String savePath = '';

  /// 下载进度 0.0 ~ 1.0（响应式，供弹窗内 `Obx` 刷新）
  var progress = 0.0.obs;

  /// Dio 取消令牌，取消下载时使用
  final cancel = CancelToken();

  /// 下载完成回调，参数为本地文件路径
  final Function(String filePath) completed;

  /// 是否正在下载（响应式，控制弹窗按钮显隐）
  var isDownloading = false.obs;

  /// 创建下载器并立即弹出进度弹窗开始下载
  ///
  /// [url] 下载地址；[isShowCancel] 是否显示取消按钮；[completed] 完成回调。
  Downloader({
    required this.url,
    bool isShowCancel = true,
    required this.completed,
  }) {
    fileName = url.substring(url.lastIndexOf('/') + 1);
    var height = MediaQuery.of(Get.overlayContext!).size.height;
    var width = MediaQuery.of(Get.overlayContext!).size.width;
    final double widgetWidth = min(height, width) * 0.618;

    showDialog<String>(
      context: Get.overlayContext!,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return PopScope(
          //拦截返回键
          canPop: false,
          child: Dialog(
            child: SizedBox(
              width: widgetWidth,
              height: 160,
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Text('widget_downloading_file'.trArgs([fileName])),
                    const SizedBox(height: 15),
                    Obx(() => Row(
                          children: [
                            Expanded(
                              flex: 1,
                              child: LinearProgressIndicator(
                                backgroundColor: Colors.grey,
                                color: Colors.blue,
                                value: progress.value,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text('${(progress.value * 1000).ceil() / 10}%'),
                          ],
                        )),
                    const SizedBox(height: 15),
                    Obx(() => Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (!isDownloading.value)
                              TextButton(
                                onPressed: () => completed.call(savePath),
                                child: Text(
                                  'widget_install'.tr,
                                  style: const TextStyle(color: Colors.blue),
                                ),
                              ),
                            if (!isDownloading.value)
                              TextButton(
                                onPressed: () => startDownload(),
                                child: Text(
                                  'widget_redownload'.tr,
                                  style: const TextStyle(color: Colors.green),
                                ),
                              ),
                            if (isShowCancel)
                              TextButton(
                                onPressed: () {
                                  if (isDownloading.value) cancel.cancel();
                                  Get.back();
                                },
                                child: Text(
                                  'dialog_default_cancel'.tr,
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ),
                          ],
                        ))
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    getFileSavePath(url).then((path) async {
      savePath = path;
      startDownload();
      //是apk的话需要检查文件是否已下载，且不关闭弹窗。否则一律走下载流程
      // if (path.endsWith('.apk') &&
      //     await file.exists() &&
      //     await file.length() > 0) {
      //   progress.value = 1;
      // } else {
      //   startDownload();
      // }
    });
  }

  /// 开始（或重新开始）下载，成功后关闭弹窗并触发 [completed]
  Future<void> startDownload() async {
    isDownloading.value = true;
    progress.value = 0.0;
    try {
      await Dio().download(
        url,
        savePath,
        cancelToken: cancel,
        options: Options(
          receiveTimeout: const Duration(minutes: 2),
          contentType: Headers.jsonContentType,
        ),
        onReceiveProgress: (int count, int total) {
          progress.value = count / total;
        },
      ).then((value) {
        isDownloading.value = false;
        Get.back();
        completed.call(savePath);
      });
    } on DioException catch (e) {
      isDownloading.value = false;
      logger.e('error:$e');
      if (e.type != DioExceptionType.cancel) {
        errorDialog(content: 'widget_download_exception'.trArgs([e.toString()]));
      }
    } on Exception catch (e) {
      isDownloading.value = false;
      logger.e('error:${e.toString()}');
      errorDialog(content: 'widget_error_occurred'.trArgs([e.toString()]));
    } on Error catch (e) {
      isDownloading.value = false;
      logger.e('error:${e.toString()}');
      errorDialog(content: 'widget_exception_occurred'.trArgs([e.toString()]));
    }
  }
}

/// 清理临时目录下已存在的 apk 文件（升级安装前调用，避免占用空间）
Future<void> deleteExistsAPK() async {
  var temporary = await getTemporaryDirectory();
  Directory directory = Directory('${temporary.path}/');
  if (await directory.exists()) {
    debugPrint('文件夹存在:${directory.path}');
    var files = await directory.list().toList();
    for (var f in files) {
      if (f is File) {
        debugPrint('文件：${f.path} 大小：${await f.size()}');
      }
    }
    var apkFiles = files.where((entity) {
      if (entity is File) {
        return entity.path.toLowerCase().endsWith('.apk');
      }
      return false;
    }).toList();
    for (var file in apkFiles) {
      file.deleteSync();
      debugPrint('删除文件:${file.path}');
    }
  }
}

/// 根据下载地址计算本地保存路径（系统临时目录 + 文件名）
///
/// [url] 下载地址，文件名取其最后一段。
Future<String> getFileSavePath(String url) async {
  var fileName = url.substring(url.lastIndexOf('/') + 1);
  var temporary = await getTemporaryDirectory();
  var savePath = '${temporary.path}/$fileName';
  logger.i('url:$url \nsavePath：$savePath\nfileName：$fileName');
  return savePath;
}
