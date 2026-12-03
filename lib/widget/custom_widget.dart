import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_auto_size_text/flutter_auto_size_text.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jd_flutter/bean/home_button.dart';
import 'package:jd_flutter/translation.dart';
import 'package:jd_flutter/utils/app_init.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:jd_flutter/widget/dialogs.dart';

/// App 全局页面背景装饰（左上到右下的渐变色）
///
/// 使用说明：测试环境（[isTestUrl] 为 true）返回蓝绿渐变以便与正式环境区分，
/// 正式环境为米绿→浅蓝渐变；直接用于 `Container(decoration: backgroundColor())`。
BoxDecoration backgroundColor() => BoxDecoration(
      gradient: LinearGradient(
        colors: isTestUrl()
            ? [
                Colors.blue.shade200,
                Colors.green.shade200,
              ]
            : [
                const Color.fromARGB(0xff, 0xe4, 0xe8, 0xda),
                const Color.fromARGB(0xff, 0xba, 0xe9, 0xed)
              ],
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
      ),
    );

/// 带磁盘/内存缓存的网络图片（自动限制解码尺寸以降低内存占用）
///
/// 使用说明：
/// - `url` 为空或加载失败时显示 [errorWidget]，未传则回退为 App logo 占位图；
/// - [width]/[height] 不为空时按 3 倍像素比设置 `memCacheWidth/Height`，
///   避免小缩略图把整张大图解码进内存；
/// - 加载中默认透明占位，可通过 [loadingWidget] 自定义骨架屏。
///
/// 示例：
/// ```dart
/// cachedNetworkImage(
///   userInfo?.avatar,
///   width: 40,
///   height: 40,
///   fit: BoxFit.cover,
/// )
/// ```
Widget cachedNetworkImage(
  String? url, {
  double? width,
  double? height,
  BoxFit? fit,
  Color? color,
  Widget? errorWidget,
  Widget? loadingWidget,
}) {
  // 根据Widget显示尺寸计算内存缓存中的解码尺寸
  // 默认按3x像素比计算，避免为小缩略图解码整张大图浪费内存
  int? memCacheWidth;
  int? memCacheHeight;
  if (width != null) {
    memCacheWidth = (width * 3.0).round();
  }
  if (height != null) {
    memCacheHeight = (height * 3.0).round();
  }

  if (url.isNullOrEmpty()) {
    return errorWidget ??
        Image.asset(
          'assets/images/ic_logo.png',
          width: width,
          height: height,
          color: color ?? Colors.blue,
        );
  }
  return CachedNetworkImage(
    imageUrl: url!,
    width: width,
    height: height,
    fit: fit,
    color: color,
    memCacheWidth: memCacheWidth,
    memCacheHeight: memCacheHeight,
    errorWidget: (ctx, err, st) =>
        errorWidget ??
        Image.asset(
          'assets/images/ic_logo.png',
          width: width,
          height: height,
          color: color ?? Colors.blue,
        ),
    placeholder: (ctx, url) => loadingWidget ?? const SizedBox.shrink(),
  );
}

/// 页面基础框架：渐变背景 + 透明 AppBar + SafeArea 内容区
///
/// 使用说明：
/// - [title] 为空时使用全局 `functionTitle` 作为标题，标题自动单行缩放（8~20 号）；
/// - [actions] 追加到 AppBar 右侧；
/// - [popTitle] 非空时会拦截返回键并弹出退出确认框（内容为 popTitle），适合“作业中”防误退页面。
///
/// 示例：
/// ```dart
/// return pageBody(
///   title: '标签重打',
///   actions: [IconButton(onPressed: scan, icon: const Icon(Icons.qr_code))],
///   body: ListView(...),
/// );
/// ```
Container pageBody({
  String? title,
  List<Widget>? actions,
  String popTitle = '',
  required Widget body,
}) {
  return Container(
    decoration: backgroundColor(),
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: AutoSizeText(
          title ?? functionTitle,
          maxLines: 1,
          minFontSize: 8,
          maxFontSize: 20,
        ),
        actions: [
          ...?actions,
        ],
      ),
      body: SafeArea(
        child: popTitle.isNotEmpty
            ? PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, result) {
                  if (!didPop) exitDialog(content: popTitle);
                },
                child: body,
              )
            : body,
      ),
    ),
  );
}

/// 页面框架 + 底部弹出查询面板（AppBar 右侧自带搜索按钮）
///
/// 使用说明：
/// - 点击 AppBar 搜索图标从底部弹出 sheet，内容为 [bottomSheet] 控件列表，底部固定「查询」按钮；
/// - 点查询会先关闭 sheet 再执行 [query] 回调（通常在其中发起列表查询并刷新 state）；
/// - [popTitle] 行为同 [pageBody]：非空时拦截返回键并弹退出确认框。
///
/// 示例：
/// ```dart
/// return pageBodyWithBottomSheet(
///   title: '生产任务',
///   bottomSheet: [EditText(hint: '工单号', onChanged: (v) => no = v)],
///   query: () => logic.query(),
///   body: Obx(() => buildList()),
/// );
/// ```
Widget pageBodyWithBottomSheet({
  String? title,
  List<Widget>? actions,
  bool? isShow,
  required List<Widget> bottomSheet,
  required Function() query,
  String popTitle = '',
  required Widget body,
}) {
  return Container(
    decoration: backgroundColor(),
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: AutoSizeText(
          title ?? functionTitle,
          maxLines: 1,
          minFontSize: 8,
          maxFontSize: 20,
        ),
        actions: [
          ...?actions,
          Builder(
            //不加builder会导致openDrawer崩溃
            builder: (context) => IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                showSheet(
                  context: context,
                  body: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 10),
                      ...bottomSheet,
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                              query.call();
                            },
                            child: Text(
                              'page_title_with_drawer_query'.tr,
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  scrollControlled: true,
                );
              },
            ),
          )
        ],
      ),
      body: SafeArea(
        child: popTitle.isNotEmpty
            ? PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, result) {
                  if (!didPop) exitDialog(content: popTitle);
                },
                child: body,
              )
            : body,
      ),
    ),
  );
}

/// 页面框架 + 右侧抽屉查询面板（AppBar 右侧自带搜索按钮）
///
/// 使用说明：
/// - AppBar 搜索图标打开右侧 `endDrawer`，内容为 [queryWidgets]，底部固定「查询」按钮；
/// - 点查询会先关闭抽屉再执行 [query]；
/// - [popTitle] 非空时拦截返回键：抽屉打开则先关抽屉，否则弹退出确认框；
/// - 内部使用 `resizeToAvoidBottomInset: false`，抽屉内输入框较多时请注意键盘遮挡。
///
/// 示例：
/// ```dart
/// return pageBodyWithDrawer(
///   title: '库存查询',
///   queryWidgets: [Spinner(controller: typeController)],
///   query: () => logic.query(),
///   body: buildList(),
/// );
/// ```
Widget pageBodyWithDrawer({
  String? title,
  List<Widget>? actions,
  required List<Widget> queryWidgets,
  required Function() query,
  String popTitle = '',
  required Widget body,
}) {
  var scaffoldKey = GlobalKey<ScaffoldState>();
  return Container(
    decoration: backgroundColor(),
    child: Scaffold(
      key: scaffoldKey,
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: AutoSizeText(
          title ?? functionTitle,
          maxLines: 1,
          minFontSize: 8,
          maxFontSize: 20,
        ),
        actions: [
          ...?actions,
          Builder(
            //不加builder会导致openDrawer崩溃
            builder: (context) => IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                Scaffold.of(context).openEndDrawer();
              },
            ),
          )
        ],
      ),
      endDrawer: Drawer(
        key: GlobalKey(),
        child: ListView(children: [
          const SizedBox(height: 30),
          ...queryWidgets,
          const SizedBox(height: 30),
          Padding(
            padding: const EdgeInsets.all(10),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                onPressed: () {
                  scaffoldKey.currentState?.closeEndDrawer();
                  query.call();
                },
                child: Text(
                  'page_title_with_drawer_query'.tr,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ]),
      ),
      body: SafeArea(
        child: popTitle.isNotEmpty
            ? PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, result) {
                  if (scaffoldKey.currentState?.isEndDrawerOpen == true) {
                    scaffoldKey.currentState?.closeEndDrawer();
                  } else {
                    if (!didPop) exitDialog(content: popTitle);
                  }
                },
                child: body,
              )
            : body,
      ),
    ),
  );
}

/// 照片选择器（底部 ActionSheet：拍照 / 从相册选择）
///
/// 使用说明：
/// - 选择后自动用 `image_picker` 压缩到 75 质量、最大 700×700，再用 `image_cropper`
///   强制裁剪成 1:1 正方形，最终通过 [callback] 返回本地 `File`；
/// - 用户取消裁剪时不会回调；
/// - [title] 为空时使用多语言文案「选择照片」。
///
/// 示例：
/// ```dart
/// takePhoto(callback: (file) => logic.upload(file));
/// ```
void takePhoto({required Function(File) callback, String? title}) {
  showCupertinoModalPopup(
    context: Get.overlayContext!,
    builder: (BuildContext context) => CupertinoActionSheet(
      title: Text(
        title ?? 'home_user_setting_avatar_photo_sheet_title'.tr,
      ),
      message: Text('take_photo_sheet_message'.tr),
      actions: <CupertinoActionSheetAction>[
        CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () {
            Get.back();
            _takePhoto(false, callback);
          },
          child: Text('take_photo_photo_sheet_take_photo'.tr),
        ),
        CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () {
            Get.back();
            _takePhoto(true, callback);
          },
          child: Text('take_photo_photo_sheet_select_photo'.tr),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(
        isDefaultAction: true,
        onPressed: () => Get.back(),
        child: Text(
          'dialog_default_cancel'.tr,
          style: const TextStyle(color: Colors.grey),
        ),
      ),
    ),
  );
}

/// 实际取图实现：[isGallery] 为 true 走相册，否则走相机；裁剪为 1:1 后回调文件
Future<void> _takePhoto(bool isGallery, Function(File) callback) async {
  //获取照片
  var xFile = await ImagePicker().pickImage(
    imageQuality: 75,
    maxWidth: 700,
    maxHeight: 700,
    source: isGallery ? ImageSource.gallery : ImageSource.camera,
  );
  var cFile = await ImageCropper().cropImage(
    sourcePath: xFile!.path,
    aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
    // aspectRatioPresets: [CropAspectRatioPreset.square],
    uiSettings: [
      AndroidUiSettings(
        toolbarTitle: 'cropper_title'.tr,
        toolbarColor: Colors.blueAccent,
        toolbarWidgetColor: Colors.white,
        initAspectRatio: CropAspectRatioPreset.square,
        lockAspectRatio: true,
      ),
      IOSUiSettings(
        title: 'cropper_title'.tr,
        cancelButtonTitle: 'cropper_cancel'.tr,
        doneButtonTitle: 'cropper_confirm'.tr,
        aspectRatioPickerButtonHidden: true,
        resetAspectRatioEnabled: false,
        aspectRatioLockEnabled: true,
      ),
      WebUiSettings(context: Get.overlayContext!),
    ],
  );
  if (cFile != null) callback.call(File(cFile.path));
}

/// 底部浮动提示条（成功绿色 / 警告红色）
///
/// 使用说明：
/// - 优先使用当前页面 `ScaffoldMessenger` 展示并先 `hideCurrentSnackBar()`，
///   避免 GetX snackbar 全局队列在 `close(withAnimations:false)` 时抛错导致队列卡死
///   （历史问题：扫码时没提示、退出页面后才集中弹出）；
/// - 拿不到 Scaffold 时兜底走 `Get.snackbar`；
/// - [isWarning] 为 true 时红色警示样式，否则绿色信息样式；[title] 为空时按类型取默认文案。
///
/// 示例：
/// ```dart
/// showSnackBar(message: '扫描成功', isWarning: false);
/// ```
void showSnackBar({
  bool? isWarning,
  String? title,
  required String message,
  Duration duration = const Duration(seconds: 3), // 添加持续时间参数，默认3秒
}) {
  var warn = isWarning == true;
  var titleText = title ??
      (warn
          ? 'snack_bar_default_wrong'.tr
          : 'dialog_default_title_information'.tr);
  var backgroundColor =
      warn ? Colors.redAccent.shade100 : Colors.greenAccent.shade100;
  var colorText = warn ? Colors.white : Colors.blue.shade900;

  //优先用当前页面的 ScaffoldMessenger 显示：
  //GetX 的 snackbar 是全局单队列，且 instantInit=false 时要等下一帧才插入 overlay，
  //前一条 snackbar 被 close(withAnimations:false) 时若尚未初始化会抛 Error，
  //导致 GetQueue 卡死、后续提示一直排队（表现为扫码时没提示、关掉页面后才弹出来）。
  var context = Get.context;
  var messenger = context == null ? null : ScaffoldMessenger.maybeOf(context);
  if (messenger != null) {
    snackbarController = null;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titleText,
                style: TextStyle(fontWeight: FontWeight.bold, color: colorText),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                style: TextStyle(fontSize: 14, color: colorText),
              ),
            ],
          ),
          backgroundColor: backgroundColor,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(10),
          duration: duration, // 使用传入的持续时间
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    return;
  }

  //兜底：没有 Scaffold 的场景（如部分全屏路由）仍走 GetX
  if (Get.isSnackbarOpen) {
    try {
      snackbarController?.close(withAnimations: false);
    } catch (e) {
      // 忽略已处置的 Snackbar 错误
      debugPrint('Snackbar already disposed: $e');
    }
  }
  snackbarController = Get.snackbar(
    instantInit: true,
    titleText,
    message,
    margin: const EdgeInsets.all(10),
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: backgroundColor,
    colorText: colorText,
    snackbarStatus: (state) {
      snackbarStatus = state;
    },
    duration: duration, // 使用传入的持续时间
  );
}

/// 扫码计数提示当前插入的 OverlayEntry（同一时刻只保留一条）
OverlayEntry? _scanTipsOverlay;

/// 扫码计数提示（屏幕中上方大号「+1」闪一下，带模糊背景）
///
/// 使用说明：
/// - 优先插入 `OverlayEntry` 实现（不占用 snackbar 队列），同一时刻只保留一条；
/// - 拿不到 Overlay 时兜底走 `Get.snackbar`（透明底色 + 大号 AutoSizeText）；
/// - [duration] 是停留时间（不含进出场动画 220ms），[tips] 可传「+1」「+5」等。
///
/// 示例：
/// ```dart
/// showScanTips(tips: '+1');
/// ```
void showScanTips({
  String tips = '+1',
  Color color = Colors.blueAccent,
  Duration duration = const Duration(milliseconds: 300),
}) {
  var context = Get.context;
  var overlay =
      context == null ? null : Overlay.maybeOf(context, rootOverlay: true);

  //兜底：拿不到 Overlay 时仍走 GetX
  if (overlay == null) {
    if (Get.isSnackbarOpen) {
      try {
        snackbarController?.close(withAnimations: false);
      } catch (e) {
        debugPrint('Snackbar already disposed: $e');
      }
    }
    snackbarController = Get.snackbar(
      instantInit: true,
      '',
      '',
      messageText: Center(
        child: AutoSizeText(
          tips,
          maxLines: 1,
          minFontSize: 150,
          maxFontSize: 200,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
      duration: duration,
      // margin: const EdgeInsets.all(10),
      overlayBlur: 5,
      barBlur: 0,
      overlayColor: Colors.transparent,
      reverseAnimationCurve: Curves.easeInOut,
      backgroundColor: Colors.transparent,
    );
    return;
  }

  //直接插入 overlay：立即显示、不经过 GetX 队列，连续扫码也不会叠加
  _removeScanTips();
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _ScanTipsOverlay(
      tips: tips,
      color: color,
      duration: duration,
      onFinished: () {
        if (identical(_scanTipsOverlay, entry)) _removeScanTips();
      },
    ),
  );
  _scanTipsOverlay = entry;
  overlay.insert(entry);
}

void _removeScanTips() {
  try {
    _scanTipsOverlay?.remove();
  } catch (e) {
    debugPrint('ScanTips overlay already removed: $e');
  }
  _scanTipsOverlay = null;
}

/// 扫码计数提示：从顶部滑入 + 淡入，停留后淡出移除
/// 扫码计数提示的 Overlay 内容：从顶部滑入 + 淡入，停留后淡出并自行移除
class _ScanTipsOverlay extends StatefulWidget {
  const _ScanTipsOverlay({
    required this.tips,
    required this.color,
    required this.duration,
    required this.onFinished,
  });

  /// 提示文字（如 "+1"）
  final String tips;

  /// 文字颜色
  final Color color;

  /// 动画播放完毕后的停留时长
  final Duration duration;

  /// 出场动画结束回调（用于从 Overlay 移除自身）
  final VoidCallback onFinished;

  @override
  State<_ScanTipsOverlay> createState() => _ScanTipsOverlayState();
}

/// 扫码提示动画状态：滑入 → 停留 → 淡出 → 通知外部移除
class _ScanTipsOverlayState extends State<_ScanTipsOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -0.6),
    end: Offset.zero,
  ).animate(CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
  ));

  @override
  void initState() {
    super.initState();
    _play();
  }

  Future<void> _play() async {
    await _controller.forward();
    await Future.delayed(widget.duration);
    if (!mounted) return;
    await _controller.reverse();
    if (!mounted) return;
    widget.onFinished();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: const SizedBox.expand(),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 60,
              ),
              child: SlideTransition(
                position: _slide,
                child: FadeTransition(
                  opacity: _fade,
                  child: AutoSizeText(
                    widget.tips,
                    maxLines: 1,
                    minFontSize: 150,
                    maxFontSize: 200,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: widget.color,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 滚轮选择器（CupertinoPicker 样式封装）
///
/// 使用说明：
/// - [items] 为每个选项的 Widget（通常是 `Text`），[controller] 控制选中项；
/// - [itemChanged] 在滚动选中变化时回调下标；
/// - 固定 `itemExtent: 32`、带放大镜效果（`useMagnifier`）。
///
/// 示例：
/// ```dart
/// getCupertinoPicker(
///   items: names.map((v) => Text(v)).toList(),
///   controller: scrollController,
///   itemChanged: (i) => selectedIndex = i,
/// )
/// ```
Widget getCupertinoPicker({
  /// 选项列表
  required List<Widget> items,

  /// 滚动控制器（用于读取/设置选中项）
  required FixedExtentScrollController controller,

  /// 选中项变化回调，参数为新下标
  Function(int)? itemChanged,
}) {
  return CupertinoPicker(
    scrollController: controller,
    diameterRatio: 1.5,
    magnification: 1.2,
    squeeze: 1.2,
    useMagnifier: true,
    itemExtent: 32,
    onSelectedItemChanged: itemChanged,
    children: items,
  );
}

/// 二级联动滚轮选择器（左「分组」右「子项」，切换分组时右侧滚动位置归零）
///
/// 使用说明：
/// - [groupItems] 与 [subItems] 按下标一一对应，[subItems] 的长度应与 [groupItems] 一致；
/// - 右侧子项由内部 `Obx` 监听左侧下标自动切换，外部只需读取两个控制器的 `selectedItem`；
/// - 注意：右侧的 `onSelectedItemChanged` 为空实现，选中结果请在确认时读取 controller。
///
/// 示例：
/// ```dart
/// getLinkCupertinoPicker(
///   groupItems: ['线体A', '线体B'],
///   subItems: [['1号机', '2号机'], ['3号机']],
///   groupController: groupCtrl,
///   subController: subCtrl,
/// )
/// ```
Widget getLinkCupertinoPicker({
  /// 一级（分组）选项文字列表
  required List<String> groupItems,

  /// 二级（子项）选项文字列表，与 [groupItems] 按下标对应
  required List<List<String>> subItems,

  /// 一级滚轮控制器
  required FixedExtentScrollController groupController,

  /// 二级滚轮控制器（切换分组时自动回到第 0 项）
  required FixedExtentScrollController subController,
}) {
  var subIndex = 0.obs;
  final groupChildren =
      groupItems.map((data) => Text(data)).toList(growable: false);
  final subChildrenList = subItems
      .map((items) => items.map((data) => Text(data)).toList(growable: false))
      .toList(growable: false);
  return Obx(() => Row(
        children: [
          Expanded(
            child: CupertinoPicker(
              scrollController: groupController,
              onSelectedItemChanged: (value) {
                subIndex.value = value;
                subController.jumpToItem(0);
              },
              itemExtent: 22,
              squeeze: 1.2,
              children: groupChildren,
            ),
          ),
          Expanded(
            child: CupertinoPicker(
              scrollController: subController,
              onSelectedItemChanged: (value) {},
              itemExtent: 22,
              squeeze: 1.2,
              children: subChildrenList[subIndex.value],
            ),
          ),
        ],
      ));
}

/// 底部弹出容器（Cupertino 模态，自带灰底与高度限制，适配键盘顶起）
///
/// 使用说明：
/// - [height] 默认 260，内容超出需自行加滚动控件；
/// - [context] 可传当前页上下文，不传则用 `Get.overlayContext`；
/// - 适合放滚轮选择器、简单表单等轻量内容。
void showPopup(Widget widget, {BuildContext? context, double? height}) {
  showCupertinoModalPopup(
    context: context ?? Get.overlayContext!,
    builder: (context) => AnimatedPadding(
      padding: MediaQuery.of(context).viewInsets,
      duration: const Duration(milliseconds: 100),
      child: Container(
        height: height ?? 260,
        color: Colors.grey[200],
        child: widget,
      ),
    ),
  );
}

/// 通用底部弹出 sheet（模态，圆角、可滚动、避让键盘）
///
/// 使用说明：
/// - 返回值由 `showModalBottomSheet` 透传，配合 `Navigator.pop(context, value)` 取值；
/// - [scrollControlled] 默认 true（内容高度随内容走，可超过半屏）；
/// - [isDismissible] 为 false 时点击遮罩不关闭；
/// - [bodyPadding]、[borderRadius]、[bodyColor] 可自定义外观，底部自动加键盘高度 padding。
///
/// 示例：
/// ```dart
/// var result = await showSheet<String>(
///   context: Get.context!,
///   body: Column(mainAxisSize: MainAxisSize.min, children: [...]),
/// );
/// ```
Future<T?> showSheet<T>({
  required BuildContext context,
  required Widget body,
  bool scrollControlled = true,
  bool isDismissible = true,
  Color bodyColor = Colors.white,
  EdgeInsets? bodyPadding,
  BorderRadius? borderRadius,
}) {
  const radius = Radius.circular(16);
  borderRadius ??= const BorderRadius.only(topLeft: radius, topRight: radius);
  bodyPadding ??= const EdgeInsets.all(10);
  return showModalBottomSheet(
    isDismissible: isDismissible,
    context: context,
    elevation: 0,
    backgroundColor: bodyColor,
    shape: RoundedRectangleBorder(borderRadius: borderRadius),
    barrierColor: Colors.black.withValues(alpha: 0.25),
    constraints: BoxConstraints(
        maxHeight:
            getScreenSize().height - MediaQuery.of(context).viewInsets.top),
    isScrollControlled: scrollControlled,
    builder: (ctx) => SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(
          left: bodyPadding!.left,
          top: bodyPadding.top,
          right: bodyPadding.right,
          bottom: bodyPadding.bottom + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: body,
      ),
    ),
  );
}

/// 「标签：值」双色富文本，外层包 `Expanded`（可直接放在 Row 中自适应宽度）
///
/// 使用说明：标签用 [hintColor]，值用 [textColor]；超出 [maxLines] 显示省略号；
/// [flex] 控制在 Row 中的伸缩比例。
///
/// 示例：
/// ```dart
/// Row(children: [
///   expandedTextSpan(hint: '件号：', text: order.pieceNo ?? ''),
///   expandedTextSpan(hint: '数量：', text: order.qty.toShowString()),
/// ]);
/// ```
Widget expandedTextSpan({
  required String hint,
  Color hintColor = Colors.black,
  required String text,
  Color textColor = Colors.blueAccent,
  double fontSize = 14,
  bool isBold = true,
  int maxLines = 1,
  int flex = 1,
  TextAlign align = TextAlign.start,
}) {
  return Expanded(
      flex: flex,
      child: Text.rich(
        textAlign: align,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        TextSpan(
          children: [
            TextSpan(
              text: hint,
              style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                  color: hintColor),
            ),
            TextSpan(
              text: text,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: textColor,
              ),
            ),
          ],
        ),
      ));
}

/// 「标签：值」双色富文本（不包 Expanded），用法同 [expandedTextSpan]
///
/// 使用说明：需要固定宽度或直接放在 Column 中时用它；[isSpacing] 为 true 时两段文字间加空格。
Text textSpan({
  required String hint,
  Color hintColor = Colors.black,
  required String text,
  Color textColor = Colors.blueAccent,
  double fontSize = 14,
  bool isBold = true,
  bool isSpacing = false,
  int maxLines = 1,
}) {
  return Text.rich(
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    TextSpan(
      children: [
        TextSpan(
          text: isSpacing ? '  $hint' : hint,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: hintColor,
          ),
        ),
        TextSpan(
          text: text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: textColor,
          ),
        ),
      ],
    ),
  );
}

/// 横向进度条 + 居中百分比文字（值显示为 `xx%`）
///
/// 使用说明：
/// - 进度值按 `value / max` 计算并保留 3 位小数，居中叠加在进度条上；
/// - [height] 控制条高（默认 20），圆角 100 呈胶囊形；
/// - 无需百分比文字时改用 [CustomProgressIndicator]（显示 `value/max`）。
///
/// 示例：
/// ```dart
/// PercentIndicator(max: 100, value: 66)
/// ```
class PercentIndicator extends StatelessWidget {
  /// 总量（分母），为 0 时百分比会异常，请保证 > 0
  final double max;

  /// 当前值（分子）
  final double value;

  /// 进度条高度，默认 20
  final double? height;

  /// 进度条前景色，默认绿色
  final Color? color;

  /// 进度条背景色，默认灰色
  final Color? backgroundColor;

  /// 百分比文字颜色，默认 `Colors.black87`
  final Color? textColor;

  /// 创建百分比进度条
  const PercentIndicator({
    super.key,
    required this.max,
    required this.value,
    this.height,
    this.color,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    var percent = (value.div(max).toStringAsFixed(3)).toDoubleTry();
    return Stack(
      children: [
        Center(
          child: LinearProgressIndicator(
            borderRadius: const BorderRadius.all(Radius.circular(100)),
            value: percent,
            minHeight: height ?? 20,
            backgroundColor: backgroundColor ?? Colors.grey.shade300,
            color: color ?? Colors.green.shade400,
          ),
        ),
        Center(
          child: Text(
            '${percent.mul(100).toShowString()}%',
            style: TextStyle(
              color: textColor ?? Colors.black87,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

/// 横向进度条 + 居中 `value/max` 文字（如 `3/10`）
///
/// 使用说明：
/// - `value` 与 `max` 同时为 0 时进度按 0 处理，不会出现除零异常；
/// - 适合“已完成/总数”场景；需要百分比显示请用 [PercentIndicator]。
///
/// 示例：
/// ```dart
/// CustomProgressIndicator(max: 10, value: 3)
/// ```
class CustomProgressIndicator extends StatelessWidget {
  /// 总量（分母）
  final double max;

  /// 当前值（分子）
  final double value;

  /// 进度条高度，默认 20
  final double? height;

  /// 进度条前景色，默认绿色
  final Color? color;

  /// 进度条背景色，默认灰色
  final Color? backgroundColor;

  /// 文字颜色，默认 `Colors.black87`
  final Color? textColor;

  /// 创建进度条
  const CustomProgressIndicator({
    super.key,
    required this.max,
    required this.value,
    this.height,
    this.color,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    var percent = 0.0;
    if (value != 0 || max != 0) {
      percent = (value.div(max).toStringAsFixed(3)).toDoubleTry();
    }

    return Stack(
      children: [
        Center(
          child: LinearProgressIndicator(
            borderRadius: const BorderRadius.all(Radius.circular(100)),
            value: percent,
            minHeight: height ?? 20,
            backgroundColor: backgroundColor ?? Colors.grey.shade300,
            color: color ?? Colors.green.shade400,
          ),
        ),
        Center(
          child: Text(
            '${value.toShowString()}/${max.toShowString()}',
            style: TextStyle(
              color: textColor ?? Colors.black87,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

/// 带边框的文本单元格（已包 `Expanded`，可直接放进 Row 做表格列）
///
/// 使用说明：
/// - [text] 为空时只渲染带边框的空白占位（高度按 `maxLines * 35`），保持表格对齐；
/// - [click] 非空时整格可点击；
/// - 与 [FrameText] 的差别：本类外层带 `Expanded`，[FrameText] 需自行控制宽度。
///
/// 示例：
/// ```dart
/// Row(children: [
///   ExpandedFrameText(text: '件号', isBold: true),
///   ExpandedFrameText(text: order.pieceNo ?? '', flex: 2),
/// ]);
/// ```
class ExpandedFrameText extends StatelessWidget {
  /// 点击回调，为空时不可点击
  final Function? click;

  /// 边框颜色，默认灰色
  final Color? borderColor;

  /// 背景色，默认透明
  final Color? backgroundColor;

  /// 文字颜色，默认 `Colors.black87`
  final Color? textColor;

  /// 在 Row 中的伸缩比例，默认 1
  final int? flex;

  /// 单行最小高度，默认 35
  final int? lineHeight;

  /// 内边距，默认 5
  final EdgeInsets? padding;

  /// 文字对齐方式，默认左对齐居中
  final AlignmentGeometry? alignment;

  /// 是否加粗，默认 false
  final bool isBold;

  /// 单元格文字
  final String text;

  /// 最大行数，默认 1（超出省略）
  final int? maxLines;

  /// 创建带框文本格
  const ExpandedFrameText({
    super.key,
    this.click,
    this.borderColor,
    this.backgroundColor,
    this.textColor,
    this.flex,
    this.lineHeight,
    this.padding,
    this.alignment,
    this.isBold = false,
    required this.text,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    var maxLinesValue = maxLines!;
    var widget = Container(
      // height: (maxLinesValue * (lineHeight ?? 35)).toDouble(),
      padding: padding ?? const EdgeInsets.all(5),
      constraints: BoxConstraints(minHeight: (lineHeight ?? 35).toDouble()),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor ?? Colors.grey),
        color: backgroundColor ?? Colors.transparent,
      ),
      alignment: alignment ?? Alignment.centerLeft,
      child: Text(
        maxLines: maxLinesValue,
        overflow: TextOverflow.ellipsis,
        text,
        strutStyle: const StrutStyle(
          forceStrutHeight: true,
          leading: 0.5,
        ),
        style: TextStyle(
          color: textColor ?? Colors.black87,
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
    return Expanded(
      flex: flex ?? 1,
      child: text.isEmpty
          ? Container(
              height: (maxLinesValue * 35).toDouble(),
              decoration: BoxDecoration(
                border: Border.all(color: borderColor ?? Colors.grey),
                color: backgroundColor ?? Colors.transparent,
              ),
            )
          : click == null
              ? widget
              : GestureDetector(
                  onTap: () => click!.call(),
                  child: widget,
                ),
    );
  }
}

/// 带边框的文本块（宽度由外部约束，高度固定为 `maxLines * 35`）
///
/// 使用说明：
/// - [text] 为空时只渲染带边框的空白占位，用于保持表格行高一致；
/// - 放在 Row 中时需要外层 `Expanded`/`SizedBox` 提供宽度，否则建议直接用 [ExpandedFrameText]。
///
/// 示例：
/// ```dart
/// FrameText(text: '合计', isBold: true, maxLines: 2)
/// ```
class FrameText extends StatelessWidget {
  /// 点击回调，为空时不可点击
  final Function? click;

  /// 边框颜色，默认灰色
  final Color? borderColor;

  /// 背景色，默认透明
  final Color? backgroundColor;

  /// 文字颜色，默认 `Colors.black87`
  final Color? textColor;

  /// 内边距，默认 5
  final EdgeInsets? padding;

  /// 文字对齐方式，默认左对齐居中
  final AlignmentGeometry? alignment;

  /// 是否加粗，默认 false
  final bool isBold;

  /// 显示文字
  final String text;

  /// 最大行数（同时决定高度），默认 1
  final int? maxLines;

  /// 创建带框文本块
  const FrameText({
    super.key,
    this.click,
    this.borderColor,
    this.backgroundColor,
    this.textColor,
    this.padding,
    this.alignment,
    this.isBold = false,
    required this.text,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    var maxLinesValue = maxLines!;
    var widget = Container(
      height: (maxLinesValue * 35).toDouble(),
      padding: padding ?? const EdgeInsets.all(5),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor ?? Colors.grey),
        color: backgroundColor ?? Colors.transparent,
      ),
      alignment: alignment ?? Alignment.centerLeft,
      child: Text(
        maxLines: maxLinesValue,
        overflow: TextOverflow.ellipsis,
        text,
        strutStyle: const StrutStyle(
          forceStrutHeight: true,
          leading: 0.5,
        ),
        style: TextStyle(
          color: textColor ?? Colors.black87,
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
    return text.isEmpty
        ? Container(
            height: (maxLinesValue * 35).toDouble(),
            decoration: BoxDecoration(
              border: Border.all(color: borderColor ?? Colors.grey),
              color: backgroundColor ?? Colors.transparent,
            ),
          )
        : click == null
            ? widget
            : GestureDetector(
                onTap: () => click!.call(),
                child: widget,
              );
  }
}

/// 1:1 圆形/圆角头像（宽度由父容器决定，内部 `AspectRatio` 锁比例）
///
/// 使用说明：
/// - `url` 为空或加载失败时显示 App logo 占位；
/// - 加载中显示灰色底 + 人形图标，图标大小按宽度 0.6 自适应；
/// - [borderRadius] 默认 7，传大值（如 `width/2`）可做正圆头像。
///
/// 示例：
/// ```dart
/// SizedBox(width: 60, child: avatarPhoto(userInfo?.avatar, borderRadius: 30))
/// ```
Widget avatarPhoto(String? url, {double? borderRadius}) {
  return AspectRatio(
    aspectRatio: 1 / 1,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius ?? 7),
      child: url == null
          ? Image.asset(
              'assets/images/ic_logo.png',
              color: Colors.blue,
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                return CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.fill,
                  placeholder: (context, url) => Container(
                    color: Colors.grey.shade200,
                    child: Icon(
                      Icons.person,
                      color: Colors.blue.shade300,
                      size: constraints.maxWidth * 0.6,
                    ),
                  ),
                  errorWidget: (ctx, err, stackTrace) => Image.asset(
                    'assets/images/ic_logo.png',
                    color: Colors.blue,
                  ),
                );
              },
            ),
    ),
  );
}

/// 自适应选择器：选项 ≥2 时显示滚轮，≤1 时直接显示结果文字，空列表显示错误提示
///
/// 使用说明：
/// - [list] 为候选项（任意类型，内部 `toString()` 显示）；
/// - 选项数 > 1：移动端「标题 + 滚轮」纵向排列、桌面端左右排列，容器高度 120；
/// - 选项数为 1：直接用 [textSpan] 展示该值，高度 35（错误文案超过 15 字时为 50）；
/// - 列表为空：显示红色 [errorMsg]；
/// - [select] 在滚轮选中变化时回调下标。
///
/// 示例：
/// ```dart
/// SelectView(
///   hint: '机台：',
///   list: machineList,
///   errorMsg: '未查询到机台',
///   select: (i) => selected = machineList[i],
/// )
/// ```
class SelectView extends StatelessWidget {
  /// 候选项列表
  final List<dynamic> list;

  /// 滚轮控制器（用于外部读取/设置选中项）
  final FixedExtentScrollController? controller;

  /// 列表为空时显示的红色提示文字
  final String errorMsg;

  /// 标题文字（如「机台：」）
  final String hint;

  /// 选中项变化回调，参数为下标
  final Function(int)? select;

  /// 创建选择器
  const SelectView({
    super.key,
    required this.list,
    this.controller,
    this.errorMsg = '',
    this.hint = '',
    this.select,
  });

  @override
  Widget build(BuildContext context) {
    final pickerChildren = list
        .map((v) => Center(
              child: AutoSizeText(
                v.toString(),
                maxLines: 1,
                minFontSize: 8,
                maxFontSize: 16,
                style: const TextStyle(color: Colors.blue),
              ),
            ))
        .toList(growable: false);
    final weights = <Widget>[
      Text(
        hint,
        style: const TextStyle(
          color: Colors.black87,
          fontWeight: FontWeight.bold,
        ),
      ),
      Expanded(
          child: CupertinoPicker(
        scrollController: controller,
        magnification: 1.2,
        useMagnifier: true,
        itemExtent: 26,
        onSelectedItemChanged: (v) => select?.call(v),
        children: pickerChildren,
      ))
    ];

    return Container(
      height: list.length > 1
          ? 120
          : errorMsg.length > 15
              ? 50
              : 35,
      width: double.infinity,
      margin: const EdgeInsets.all(5),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(list.length > 1 ? 10 : 25),
      ),
      child: list.length > 1
          ? GetPlatform.isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: weights)
              : Row(children: weights)
          : list.isEmpty
              ? AutoSizeText(
                  errorMsg,
                  style: const TextStyle(color: Colors.red),
                  maxLines: 2,
                  minFontSize: 12,
                  maxFontSize: 16,
                )
              : textSpan(hint: hint, text: list[0].toString(), maxLines: 2),
    );
  }
}

/// 判断颜色是否为深色（用于自动决定前景文字用黑还是白）
///
/// 使用说明：按 `0.299R + 0.587G + 0.114B` 计算灰度，灰度 < 0.3 视为深色；
/// 透明色固定返回 false。
bool isDeepColor(Color color) {
  if (color == Colors.transparent) {
    return false;
  }
  var grayscale = 0.299 * color.r + 0.587 * color.g + 0.114 * color.b;
  //灰阶值小于到30%认定为深色。
  return grayscale < 0.3;
}

/// 横向占比条形图（按比例分段着色，段内显示「百分比 颜色名」）
///
/// 使用说明：
/// - [ratioList] 每项为 `[百分比(double), 颜色描述(String)]`，颜色名通过
///   `getColorByDescription()` 映射为具体颜色，空字符串视为「无色」；
/// - 各段宽度用 `Expanded(flex: percent.toInt())` 按比例分配，百分比总和应为 100；
/// - 首段左圆角、末段右圆角，深色底自动切换白色文字（见 [isDeepColor]）。
///
/// 示例：
/// ```dart
/// RatioBarChart(ratioList: [
///   [30.0, '红'],
///   [70.0, '蓝'],
/// ])
/// ```
class RatioBarChart extends StatelessWidget {
  /// 图表宽度，默认占满父容器
  final double width;

  /// 占比数据，每项为 `[百分比(double), 颜色描述(String)]`
  final List<List<dynamic>> ratioList;

  /// 创建占比条形图
  const RatioBarChart({
    super.key,
    this.width = double.infinity,
    required this.ratioList,
  });

  @override
  Widget build(BuildContext context) {
    var list = <Widget>[];
    var radius = const Radius.circular(13);
    for (var i = 0; i < ratioList.length; ++i) {
      var percent = (ratioList[i][0] as double);
      var colorName = (ratioList[i][1] as String);
      var color = colorName.getColorByDescription();
      var text = Center(
          child: Text(
        '${percent.toShowString()}% ${colorName.isEmpty ? '无色' : colorName}',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: isDeepColor(color) ? Colors.white : Colors.black,
        ),
      ));
      list.add(
        Expanded(
          flex: percent.toInt(),
          child: i == 0
              ? Container(
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(
                      topLeft: radius,
                      bottomLeft: radius,
                    ),
                    color: color,
                  ),
                  child: text,
                )
              : i == ratioList.length - 1
                  ? Container(
                      height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.only(
                          topRight: radius,
                          bottomRight: radius,
                        ),
                        color: color,
                      ),
                      child: text,
                    )
                  : Container(height: 50, color: color, child: text),
        ),
      );
    }

    return Container(
      height: 50,
      width: width,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.blueAccent,
          width: 2,
        ),
      ),
      child: Row(children: list),
    );
  }
}

/// 切换语言弹窗（滚轮选择 简体中文/English/Indonesian/မြန်မာ）
///
/// 使用说明：
/// - 打开时定位到当前语言；确认后调用 `LanguageController.changeLanguage` 并 `Get.back()`；
/// - 取消/确认按钮文案会随所选语言实时切换（内置中/印尼/英文三套文案）；
/// - [changed] 在语言切换成功并关闭弹窗后回调，通常用于重建当前页面。
///
/// 示例：
/// ```dart
/// changeLanguagePopup(changed: () => Get.offAll(() => const HomeView()));
/// ```
void changeLanguagePopup({required Function() changed}) {
  var localeIndex =
      locales.indexWhere((v) => v.languageCode == Get.locale!.languageCode);
  var controller = FixedExtentScrollController(initialItem: localeIndex);
  final languageLabels =
      languages.map((s) => Center(child: Text(s))).toList(growable: false);
  String getCancel(int index) => locales[index] == localeChinese
      ? '取消'
      : locales[index] == localeIndonesian
          ? 'Batalkan'
          : 'Cancel';
  String getConfirm(int index) => locales[index] == localeChinese
      ? '确定'
      : locales[index] == localeIndonesian
          ? 'Pasti'
          : 'confirm';
  var cancelText = getCancel(localeIndex).obs;
  var confirmText = getConfirm(localeIndex).obs;
  showCupertinoModalPopup(
    context: Get.overlayContext!,
    builder: (context) => Container(
      height: 260,
      color: Colors.grey[200],
      child: Column(
        children: <Widget>[
          Container(
            height: 45,
            color: Colors.grey[200],
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () {
                    Get.back();
                  },
                  child: Obx(() => Text(
                        cancelText.value,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 20,
                        ),
                      )),
                ),
                TextButton(
                  onPressed: () {
                    LanguageController.to
                        .changeLanguage(locales[controller.selectedItem]);
                    Get.back();
                    changed.call();
                  },
                  child: Obx(() => Text(
                        confirmText.value,
                        style: const TextStyle(
                          color: Colors.blueAccent,
                          fontSize: 20,
                        ),
                      )),
                )
              ],
            ),
          ),
          Expanded(
            child: getCupertinoPicker(
              items: languageLabels,
              controller: controller,
              itemChanged: (index) {
                cancelText.value = getCancel(index);
                confirmText.value = getConfirm(index);
              },
            ),
          )
        ],
      ),
    ),
  );
}

/// 单选按钮 + 文字（必须在 `RadioGroup` 中使用，整行可点）
///
/// 使用说明：
/// - 内部会自动向上查找 `RadioGroup<T>` 祖先，找到后整行点击也能触发 `onChanged`；
/// - 找不到 `RadioGroup` 时只渲染 Radio + 文字，此时由 Radio 自身负责选中；
/// - 泛型 [T] 需与 `RadioGroup<T>` 的类型一致。
///
/// 示例：
/// ```dart
/// RadioGroup<String>(
///   groupValue: type,
///   onChanged: (v) => type.value = v ?? '',
///   child: Column(children: [
///     RadioItem(title: '全部', value: 'all'),
///     RadioItem(title: '异常', value: 'error'),
///   ]),
/// )
/// ```
class RadioItem<T> extends StatelessWidget {
  /// 右侧文字
  final String title;

  /// 该选项对应的值（与 `RadioGroup` 的 groupValue 比较）
  final T value;

  /// 创建单选行
  const RadioItem({
    super.key,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Radio(
          value: value,
          visualDensity: const VisualDensity(horizontal: -4),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        Text(title),
      ],
    );
    // 自动查找 RadioGroup 祖先，整行点击都能触发 RadioGroup.onChanged
    final radioGroup = _findRadioGroup(context);
    if (radioGroup != null) {
      return GestureDetector(
        onTap: () => radioGroup.onChanged(value),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsetsGeometry.only(left: 5, right: 5),
          child: row,
        ),
      );
    }
    return row;
  }

  RadioGroup<T>? _findRadioGroup(BuildContext context) {
    RadioGroup<T>? result;
    context.visitAncestorElements((ancestor) {
      if (ancestor.widget is RadioGroup<T>) {
        result = ancestor.widget as RadioGroup<T>;
        return false;
      }
      return true;
    });
    return result;
  }
}
