import 'dart:async';

import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// 全局加载弹窗控制器（基于 `Get.showOverlay`，单例）
///
/// 使用说明：
/// - 通过 `LoadingController()` 获取唯一实例，务必 `show()` 与 `dismiss()` 成对调用；
/// - 重复 `show()` 只会更新文案，不会重复叠加弹窗；
/// - 显示期间会拦截系统返回键（`BackButtonInterceptor`），关闭时自动解除拦截；
/// - 与 [LoadingSingleton] 的区别：本类用 GetX Overlay 实现，可直接在无 Navigator 场景使用。
///
/// 示例：
/// ```dart
/// LoadingController().show('提交中...');
/// await logic.submit();
/// LoadingController().dismiss();
/// ```
class LoadingController {
  static final LoadingController _instance = LoadingController._internal();

  /// 获取全局唯一实例
  factory LoadingController() => _instance;
  LoadingController._internal();
  _LoadingOverlayState? _overlayState;
  bool _isShowing = false;
  static Completer? _currentCompleter;

  /// 显示加载弹窗；已显示时仅更新文案
  ///
  /// [text] 为弹窗提示文字，可为 null（只显示加载圈）。
  void show(String? text) {
    if (_isShowing) {
      _updateText(text);
     return;
    }
    _isShowing = true;
    // 在 overlay 弹出前同步注册返回键拦截，避免时序竞态
    BackButtonInterceptor.add(myInterceptor);

    Get.showOverlay(
      asyncFunction: () async {
        // 保持显示直到手动关闭
        final completer = Completer();
        _currentCompleter = completer;
        await completer.future;
      },
      loadingWidget: _LoadingOverlay(text, (state) => _overlayState = state),
    );
  }
  void _updateText(String? text) {
    debugPrint('_updateText  $text');
    // 直接调用 state 的更新方法
    _overlayState?._updateText(text);
  }
  /// 关闭加载弹窗并解除返回键拦截；未显示时调用无副作用
  void dismiss() {
    if(!_isShowing)return;
    BackButtonInterceptor.remove(myInterceptor);
    _currentCompleter?.complete();
    _overlayState=null;
    _isShowing = false;
  }

  /// 返回键拦截：加载弹窗显示期间返回 true（消费返回事件）
  bool myInterceptor(bool stopDefaultButtonEvent, RouteInfo info) {
    debugPrint("-----BACK BUTTON intercepted by Loading-----");
    // 当loading显示时，完全拦截返回键，不执行任何操作
    return _isShowing;
  }
}

/// 全局加载弹窗控制器（基于 `OverlayEntry` 直接插入 Overlay，单例）
///
/// 使用说明：
/// - 与 [LoadingController] 功能等价，区别是绕开 GetX 的 `showOverlay`，直接向 `Overlay` 插入条目；
/// - 同样支持重复 `show()` 只更新文案、显示期间拦截返回键；
/// - 使用前需确保 `Get.overlayContext` 可用（通常在页面内调用）。
///
/// 示例：
/// ```dart
/// LoadingSingleton().show('加载中...');
/// LoadingSingleton().dismiss();
/// ```
class LoadingSingleton {
  static final LoadingSingleton _instance = LoadingSingleton._internal();

  /// 获取全局唯一实例
  factory LoadingSingleton() => _instance;

  LoadingSingleton._internal();

  OverlayEntry? _overlayEntry;
  _LoadingOverlayState? _overlayState;

  /// 当前是否正在显示加载弹窗
  bool get isShowing => _overlayEntry != null;

  /// 显示加载弹窗；已显示时仅更新文案
  ///
  /// [text] 为弹窗提示文字，可为 null。
  void show(String? text) {
    if (_overlayEntry != null) {
      // 如果已经显示，则更新文本
      _updateText(text);
      return;
    }
    BackButtonInterceptor.add(myInterceptor);
    _overlayEntry = OverlayEntry(
      builder: (_) => _LoadingOverlay(text, (state) => _overlayState = state),
    );
    // Navigator.of(Get.overlayContext!).overlay?.insert(_overlayEntry!);
    Overlay.of(Get.overlayContext!).insert(_overlayEntry!);
  }

  void _updateText(String? text) {
    debugPrint('_updateText  $text');
    // 直接调用 state 的更新方法
    _overlayState?._updateText(text);
  }

  /// 关闭加载弹窗并解除返回键拦截；未显示时调用无副作用
  void dismiss() {
    if (isShowing) {
      _overlayEntry?.remove();
      _overlayEntry = null;
      _overlayState = null;
      BackButtonInterceptor.remove(myInterceptor);
    }
  }

  /// 返回键拦截：加载弹窗显示期间返回 true（消费返回事件）
  bool myInterceptor(bool stopDefaultButtonEvent, RouteInfo info) {
    debugPrint("-----BACK BUTTON intercepted by Loading-----");
    // 当loading显示时，完全拦截返回键，不执行任何操作
    return isShowing;
  }
}

/// 加载弹窗内部实现：半透明遮罩 + 白色圆角卡片（加载圈 + 文案）
///
/// 使用说明：仅供本文件的 [LoadingController] / [LoadingSingleton] 内部使用，外部请勿直接引用。
class _LoadingOverlay extends StatefulWidget {
  const _LoadingOverlay(this.content, this.stateSetter);

  /// 弹窗提示文字
  final String? content;

  /// State 回调，用于把内部 State 暴露给控制器以便后续动态改文案
  final Function(_LoadingOverlayState state) stateSetter;

  @override
  State<_LoadingOverlay> createState() => _LoadingOverlayState();
}

/// 加载弹窗状态：负责背景遮罩淡入动画与文案热更新
class _LoadingOverlayState extends State<_LoadingOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<Color?> _bgColor;
  String? _currentText;

  @override
  void initState() {
    super.initState();
    _currentText = widget.content;
    widget.stateSetter.call(this);
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _bgColor = ColorTween(
      begin: Colors.transparent,
      end: Colors.black54,
    ).animate(_ctrl);
    _ctrl.forward();
  }

  /// 更新弹窗文案（文案相同或已销毁时不触发重建）
  void _updateText(String? text) {
    if (_currentText != text && mounted) {
      setState(() {
        _currentText = text;
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: _bgColor,
            builder: (bc, w) => Container(color: _bgColor.value),
          ),
          Dialog(
            backgroundColor: Colors.white,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 15),
                  Text(_currentText ?? '')
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  @override
  void deactivate() {
    _ctrl.reverse();
    super.deactivate();
  }
}
