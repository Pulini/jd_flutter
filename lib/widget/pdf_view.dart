import 'package:flutter/material.dart';
import 'package:flutter_cached_pdfview/flutter_cached_pdfview.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:jd_flutter/widget/water_mark.dart';

/// 在线 PDF 预览页（每次打开都重新下载，不缓存）
///
/// 使用说明：
/// - 页面自带 AppBar（标题为 [title]）与全屏水印（当前登录人 工号 + 姓名），水印不拦截手势；
/// - 加载中显示百分比，加载失败显示错误文本；
/// - 与 [PDFViewerCachedFromUrl] 的区别：本类不做本地缓存，适合内容会频繁变化的文件。
///
/// 示例：
/// ```dart
/// Get.to(() => PDFViewerFromUrl(title: '检验报告', url: fileUrl));
/// ```
class PDFViewerFromUrl extends StatelessWidget {
  /// 创建在线 PDF 预览页
  const PDFViewerFromUrl({
    super.key,
    required this.title,
    required this.url,
  });

  /// 页面标题（AppBar 文字）
  final String title;

  /// PDF 文件地址（http/https）
  final String url;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: Stack(
        children: [
          const PDF().fromUrl(
            url,
            placeholder: (progress) => Center(child: Text('$progress %')),
            errorWidget: (error) => Center(child: Text(error.toString())),
          ),
          IgnorePointer(
            child: WaterMark(
              painter: TextWaterMarkPainter(
                text: '${userInfo?.number} ${userInfo?.name}',
                padding: const EdgeInsets.all(18),
                textStyle: const TextStyle(
                  color: Colors.black12,
                ),
                rotate: -10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 在线 PDF 预览页（带本地缓存）
///
/// 使用说明：
/// - 通过 `PDF().cachedFromUrl` 缓存到本地，同一 [url] 二次打开无需重新下载；
/// - 同样带 AppBar 标题与登录人水印（水印不拦截手势）；
/// - 若服务端同一地址内容会更新，请改用 [PDFViewerFromUrl] 避免读到旧缓存。
///
/// 示例：
/// ```dart
/// Get.to(() => PDFViewerCachedFromUrl(title: '作业指导书', url: pdfUrl));
/// ```
class PDFViewerCachedFromUrl extends StatelessWidget {
  /// 创建带缓存的在线 PDF 预览页
  const PDFViewerCachedFromUrl({
    super.key,
    required this.title,
    required this.url,
  });

  /// 页面标题（AppBar 文字）
  final String title;

  /// PDF 文件地址（http/https）
  final String url;

  @override
  Widget build(BuildContext context) {
    logger.f('跳转到看pfd--------');
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: Stack(
        children: [
          const PDF().cachedFromUrl(
            url,
            placeholder: (progress) => Center(child: Text('$progress %')),
            errorWidget: (error) => Center(child: Text(error.toString())),
          ),
          IgnorePointer(
            child: WaterMark(
              painter: TextWaterMarkPainter(
                text: '${userInfo?.number} ${userInfo?.name}',
                padding: const EdgeInsets.all(18),
                textStyle: const TextStyle(
                  color: Colors.black12,
                ),
                rotate: -10,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
