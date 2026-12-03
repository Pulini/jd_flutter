import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';

/// 本地图片查看页（可左右滑动、双指缩放，带 Hero 转场动画）
///
/// 使用说明：
/// - 作为独立页面使用，请通过 `Get.to(() => ViewFilePhoto(photos: files))` 打开；
/// - [photos] 为本地文件列表，点击时建议给缩略图设置相同的 `Hero(tag: file.path)` 以获得转场效果。
///
/// 示例：
/// ```dart
/// Get.to(() => ViewFilePhoto(photos: imageFiles));
/// ```
class ViewFilePhoto extends StatelessWidget {
  /// 创建本地图片查看页
  const ViewFilePhoto({super.key, required this.photos});

  /// 本地图片文件列表，至少一个
  final List<File> photos;

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: 'widget_view_photo'.tr,
      body: PhotoViewGallery.builder(
        backgroundDecoration: const BoxDecoration(
          color: Colors.transparent,
        ),
        scrollPhysics: const BouncingScrollPhysics(),
        itemCount: photos.length,
        builder: (c, i) {
          return PhotoViewGalleryPageOptions(
            imageProvider: FileImage(photos[i]),
            heroAttributes: PhotoViewHeroAttributes(
              tag: photos[i].path,
            ),
          );
        },
      ),
    );
  }
}

/// 网络图片查看页（可左右滑动、双指缩放，加载中显示百分比进度）
///
/// 使用说明：
/// - 作为独立页面使用，请通过 `Get.to(() => ViewNetPhoto(photos: urls))` 打开；
/// - [photos] 为图片 URL 列表，缩略图建议设置相同的 `Hero(tag: url)` 以获得转场效果。
///
/// 示例：
/// ```dart
/// Get.to(() => ViewNetPhoto(photos: imageUrls));
/// ```
class ViewNetPhoto extends StatelessWidget {
  /// 创建网络图片查看页
  const ViewNetPhoto({super.key, required this.photos});

  /// 网络图片地址列表，至少一个
  final List<String> photos;

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: 'widget_view_photo'.tr,
      body: PhotoViewGallery.builder(
        backgroundDecoration: const BoxDecoration(
          color: Colors.transparent,
        ),
        scrollPhysics: const BouncingScrollPhysics(),
        itemCount: photos.length,
        builder: (c, i) {
          return PhotoViewGalleryPageOptions(
            imageProvider: NetworkImage(photos[i]),
            heroAttributes: PhotoViewHeroAttributes(
              tag: photos[i],
            ),
          );
        },
        loadingBuilder: (context, event) {
          if (event == null) {
            return const Center(
              child: Text('Loading'),
            );
          }
          final value = event.cumulativeBytesLoaded /
              (event.expectedTotalBytes ?? event.cumulativeBytesLoaded);
          final percentage = (100 * value).floor();
          return Center(
            child: Text('$percentage%'),
          );
        },
      ),
    );
  }
}
