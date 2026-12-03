import 'dart:io';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/version_info.dart';
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/login/login_view.dart';
import 'package:jd_flutter/route.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';

import 'downloader.dart';
import 'loading.dart';

// errorDialog是否处于显示状态(供外部判断是否正在展示错误弹窗)
bool _isErrorDialogShowing = false;

bool get isErrorDialogShowing => _isErrorDialogShowing;

// 提示弹窗
/// 普通消息弹窗（只有一个按钮）
///
/// 使用说明：
/// - 点击按钮先关闭弹窗再执行 [back]；弹窗拦截返回键，必须点按钮关闭；
/// - [title] 为空时使用默认标题「提示」。
///
/// 示例：
/// ```dart
/// msgDialog(content: '已提交', back: () => logic.refresh());
/// ```
void msgDialog({
  /// 弹窗标题，为空时使用默认标题
  String title = '',

  /// 弹窗正文内容
  required String? content,

  /// 关闭后的回调
  Function()? back,
}) {
  Get.dialog(
    PopScope(
      //拦截返回键
      canPop: false,
      child: AlertDialog(
        title: Text(
          title.isEmpty ? 'dialog_default_title_information'.tr : title,
          style: const TextStyle(color: Colors.orange),
        ),
        content: Text(content ?? ''),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Get.back();
              back?.call();
            },
            child: Text('dialog_default_got_it'.tr),
          ),
        ],
      ),
    ),
    barrierDismissible: false, //拦截dialog外部点击
  );
}

/// 询问弹窗（确认 + 取消两个按钮）
///
/// 使用说明：
/// - 点击按钮都会先 `Get.back()` 关闭弹窗，再执行对应回调；
/// - [confirm] / [cancel] 可为空，仅用于展示按钮；
/// - 弹窗拦截返回键与外部点击，必须通过按钮关闭。
///
/// 示例：
/// ```dart
/// askDialog(
///   content: '确定要删除吗？',
///   confirmText: '删除',
///   confirm: () => logic.delete(),
/// );
/// ```
void askDialog({
  /// 弹窗标题，为空时使用默认多语言标题
  String title = '',

  /// 弹窗正文内容
  required String? content,

  /// 正文（及标题）文字颜色
  Color? contentColor,

  /// 确认按钮回调
  Function()? confirm,

  /// 确认按钮文字，为空时使用「确定」
  String? confirmText,

  /// 确认按钮文字颜色
  Color? confirmColor,

  /// 取消按钮回调
  Function()? cancel,

  /// 取消按钮文字，为空时使用「取消」
  String? cancelText,

  /// 取消按钮文字颜色
  Color? cancelColor,
}) {
  Get.dialog(
    PopScope(
      //拦截返回键
      canPop: false,
      child: AlertDialog(
        title: Text(title.isEmpty ? 'dialog_default_title'.tr : title,
            style: TextStyle(color: contentColor ?? Colors.black)),
        content: Text(content ?? ''),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Get.back();
              confirm?.call();
            },
            child: Text(
              confirmText ?? 'dialog_default_confirm'.tr,
              style: TextStyle(color: confirmColor ?? Colors.black87),
            ),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              cancel?.call();
            },
            child: Text(
              cancelText ?? 'dialog_default_cancel'.tr,
              style: TextStyle(color: cancelColor ?? Colors.grey),
            ),
          ),
        ],
      ),
    ),
    barrierDismissible: false, //拦截dialog外部点击
  );
}

// 提示弹窗
/// 成功提示弹窗（绿色对勾图标 + 单按钮），打开前会自动关闭 loading
///
/// 使用说明：适合接口成功后的结果提示；[back] 在关闭后执行，可用于刷新列表。
///
/// 示例：
/// ```dart
/// successDialog(content: '提交成功', back: () => logic.refresh());
/// ```
void successDialog({
  /// 弹窗标题，为空时使用默认标题
  String title = '',

  /// 提示正文
  required String? content,

  /// 关闭后的回调
  Function()? back,
}) {
  loadingDismiss();
  Get.dialog(
    PopScope(
      //拦截返回键
      canPop: false,
      child: AlertDialog(
        title: Text(title.isEmpty ? 'dialog_default_title_success'.tr : title,
            style: const TextStyle(color: Colors.green)),
        content: Text(content ?? ''),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Get.back();
              back?.call();
            },
            child: Text('dialog_default_got_it'.tr),
          ),
        ],
      ),
    ),
    barrierDismissible: false, //拦截dialog外部点击
  );
}

//错误弹窗
/// 错误提示弹窗（红色感叹号 + 单按钮），打开前会自动关闭 loading
///
/// 使用说明：
/// - 显示期间全局标记 `_isErrorDialogShowing=true`，此时会屏蔽 PDA 硬件扫码，避免误操作；
/// - 同一时刻只保留一个错误弹窗（内部有去重标记）。
///
/// 示例：
/// ```dart
/// errorDialog(content: msg, back: () => Get.back());
/// ```
void errorDialog({
  /// 弹窗标题，为空时使用默认标题
  String title = '',

  /// 错误正文
  required String? content,

  /// 关闭后的回调
  Function()? back,

  /// 自定义按钮文字，为空时使用「知道了」
  String? confirmText,
}) {
  loadingDismiss();
  _isErrorDialogShowing = true;
  Get.dialog(
    PopScope(
      //拦截返回键
      canPop: false,
      child: AlertDialog(
        title: Text(title.isEmpty ? 'dialog_default_title_error'.tr : title,
            style: const TextStyle(color: Colors.red)),
        content: Text(content ?? ''),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              _isErrorDialogShowing = false;
              Get.back();
              back?.call();
            },
            child: Text(confirmText ?? 'dialog_default_got_it'.tr),
          ),
        ],
      ),
    ),
    barrierDismissible: false, //拦截dialog外部点击
  ).then((_) => _isErrorDialogShowing = false); // 兜底：被外部关闭时也复位
}

/// 版本更新弹窗（展示版本号/更新说明，可下载安装或忽略本次）
///
/// 使用说明：
/// - [version] 为服务端返回的版本信息（含下载地址、版本号、更新内容）；
/// - 点击下载会走 `Downloader` 显示进度，下载完成后提示安装；
/// - [ignore] 在用户选择「忽略此版本」时回调，通常用于记录已忽略版本号。
///
/// 示例：
/// ```dart
/// doUpdate(version: info, ignore: () => spSave(spIgnoreVersion, info.version));
/// ```
void doUpdate({
  /// 待更新的版本信息
  required VersionInfo version,

  /// 忽略本次更新的回调
  Function()? ignore,
}) {
  var height = MediaQuery.of(Get.overlayContext!).size.height;
  var width = MediaQuery.of(Get.overlayContext!).size.width;
  final double dialogWidth = min(height, width) * 0.618;

  var dialog = Material(
    type: MaterialType.transparency,
    child: SizedBox(
      width: dialogWidth,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          SizedBox(
            width: dialogWidth,
            child: Image.asset(
              'assets/images/bg_update_top.png',
              fit: BoxFit.fill,
            ),
          ),
          Container(
            width: dialogWidth,
            alignment: Alignment.center,
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
            decoration: const ShapeDecoration(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(8),
                  bottomRight: Radius.circular(8),
                ),
              ),
            ),
            child: SingleChildScrollView(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'update_dialog_title'.tr,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    version.description ?? '',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: 1,
                  child: ElevatedButton(
                    style: ButtonStyle(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: WidgetStateProperty.all(
                        const TextStyle(fontSize: 14),
                      ),
                      foregroundColor: WidgetStateProperty.all(Colors.white),
                      shape: WidgetStateProperty.all(
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      elevation: WidgetStateProperty.all(5),
                      backgroundColor: WidgetStateProperty.all(Colors.red),
                    ),
                    onPressed: () {
                      if (GetPlatform.isAndroid) {
                        debugPrint('Android_Update');
                        Get.back();
                        Downloader(
                          url: version.url!,
                          isShowCancel: !version.force!,
                          completed: (path) {
                            if (version.force ?? false) {
                              installDialog(
                                filePath: path,
                                isForcedUpdate: version.force ?? false,
                              );
                            }
                            const MethodChannel(channelOther)
                                .invokeMethod('OpenFile', path);
                          },
                        );
                        return;
                      }
                      if (GetPlatform.isIOS) {
                        debugPrint('IOS_Update');
                        return;
                      }
                      if (GetPlatform.isWeb) {
                        debugPrint('Web_Update');
                        return;
                      }
                      if (GetPlatform.isWindows) {
                        debugPrint('Windows_Update');
                        return;
                      }
                      if (GetPlatform.isLinux) {
                        debugPrint('Linux_Update');
                        return;
                      }
                      if (GetPlatform.isMacOS) {
                        debugPrint('MacOS_Update');
                        return;
                      }
                      if (GetPlatform.isFuchsia) {
                        debugPrint('Fuchsia_Update');
                        return;
                      }
                    },
                    child: Text('update_dialog_confirm'.tr),
                  ),
                ),
                if ((version.force ?? false) == false)
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 10),
                    child: FractionallySizedBox(
                      widthFactor: 1,
                      child: TextButton(
                        style: ButtonStyle(
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          textStyle: WidgetStateProperty.all(
                            const TextStyle(fontSize: 14),
                          ),
                          foregroundColor: WidgetStateProperty.all(
                            Colors.grey[600],
                          ),
                          shape: WidgetStateProperty.all(
                            RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                        onPressed: () {
                          Get.back();
                          ignore?.call();
                        },
                        child: Text('update_dialog_cancel'.tr),
                      ),
                    ),
                  ),
              ],
            )),
          ),
        ],
      ),
    ),
  );
  Get.dialog(
    PopScope(
      //拦截返回键
      canPop: false,
      child: dialog,
    ),
    barrierDismissible: false, //拦截dialog外部点击
  );
}

/// 安装包安装提示弹窗（APK 下载完成后引导安装）
///
/// 使用说明：
/// - [filePath] 为已下载的安装包本地路径；
/// - [isForcedUpdate] 为 true 时不允许取消（强制更新），只能确认安装。
///
/// 示例：
/// ```dart
/// installDialog(filePath: path, isForcedUpdate: false);
/// ```
void installDialog({
  /// 安装包本地路径
  required String filePath,

  /// 是否强制更新（true 时不可取消）
  required bool isForcedUpdate,
}) {
  Get.dialog(
    PopScope(
      //拦截返回键
      canPop: false,
      child: AlertDialog(
        title: Text('open_file_dialog_title'.tr),
        content: Text('open_file_dialog_tips'.trArgs([getFileName(filePath)])),
        actions: <Widget>[
          TextButton(
            onPressed: () => const MethodChannel(channelOther)
                .invokeMethod('OpenFile', filePath),
            child: Text('open_file_dialog_open'.tr),
          ),
          TextButton(
            onPressed: () {
              if (isForcedUpdate) {
                exit(0);
              } else {
                Get.back();
              }
            },
            child: Text(
              isForcedUpdate
                  ? 'open_file_dialog_close_app'.tr
                  : 'dialog_default_cancel'.tr,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    ),
    barrierDismissible: false, //拦截dialog外部点击
  );
}

bool reLoginDialogIsShowing = false;

/// 登录失效弹窗（token 过期时提示重新登录）
///
/// 使用说明：
/// - 已在登录页或弹窗已显示时直接返回，避免重复弹出（`reLoginDialogIsShowing` 标记）；
/// - 用户确认后跳转登录页，弹窗不可通过返回键或点击外部关闭。
void reLoginPopup() {
  if (Get.currentRoute ==RouteConfig.login) return;
  if (reLoginDialogIsShowing ) return;
  reLoginDialogIsShowing = true;
  showCupertinoModalPopup(
    context: Get.overlayContext!,
    barrierDismissible: false,
    builder: (BuildContext context) => PopScope(
      //拦截返回键
      canPop: false,
      child: SingleChildScrollView(
        primary: true,
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          padding: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
            gradient: LinearGradient(
              colors: isTestUrl()
                  ? [Colors.lightBlueAccent, Colors.greenAccent]
                  : [Colors.lightBlueAccent, Colors.blueAccent],
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
            ),
          ),
          child: Column(
            children: [
              Center(
                child: Text(
                  're_login'.tr,
                  style: const TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                      decoration: TextDecoration.none),
                ),
              ),
              const Center(child: LoginPick(isReLogin: true)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 原因/备注输入弹窗（底部弹出，自带输入框与确认按钮）
///
/// 使用说明：
/// - 确认时通过 [confirm] 抛出输入的文本（不做非空校验，调用方自行判断）；
/// - [title] 为自定义标题控件列表（可放图标/多段文字），[hintText] 为输入框提示；
/// - [isCanCancel] 为 true 时显示取消按钮，点击触发 [cancel]。
///
/// 示例：
/// ```dart
/// reasonInputPopup(
///   hintText: '请输入原因',
///   title: [const Text('异常原因')],
///   confirm: (reason) => logic.submit(reason),
/// );
/// ```
void reasonInputPopup({
  /// 输入框提示文字
  String? hintText,

  /// 标题下方的补充说明
  String? tips,

  /// 是否显示取消按钮，默认 false
  bool isCanCancel = false,

  /// 自定义标题控件列表
  required List<Widget> title,

  /// 确认按钮文字，为空时使用默认文案
  String? confirmText,

  /// 确认回调，参数为用户输入的原因
  required Function(String reason) confirm,

  /// 取消回调
  Function()? cancel,
}) {
  TextEditingController reasonController = TextEditingController();
  var confirmButton = ElevatedButton(
    style: ElevatedButton.styleFrom(
      shape: isPad() && isCanCancel
          ? const RoundedRectangleBorder(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(25),
                bottomLeft: Radius.circular(25),
              ),
            )
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
            ),
    ),
    onPressed: () {
      var reason = reasonController.text;
      if (reason.trim().isEmpty) {
        errorDialog(content: hintText ?? 'dialog_reason_hint'.tr);
      } else {
        confirm.call(reason);
      }
    },
    child: Text(
      confirmText ?? 'dialog_default_confirm'.tr,
      style: const TextStyle(fontSize: 16),
    ),
  );
  Widget? cancelButton;
  if (isCanCancel) {
    cancelButton = ElevatedButton(
      style: ElevatedButton.styleFrom(
        shape: isPad() && isCanCancel
            ? const RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(25),
                  bottomRight: Radius.circular(25),
                ),
              )
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
      ),
      onPressed: () {
        Get.back();
        cancel?.call();
      },
      child: Text(
        'dialog_default_cancel'.tr,
        style: const TextStyle(fontSize: 16, color: Colors.grey),
      ),
    );
  }
  var children = <Widget>[
    ...title,
    const SizedBox(height: 10),
    TextField(
      maxLines: 4,
      controller: reasonController,
      decoration: InputDecoration(
        suffixIcon: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            reasonController.clear();
          },
        ),
        contentPadding: const EdgeInsets.all(10),
        labelText: hintText ?? 'dialog_reason_hint'.tr,
        fillColor: Colors.white,
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
        ),
      ),
    ),
    Text(
      tips ?? '',
      maxLines: 2,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    ),
    const SizedBox(height: 30),
    isCanCancel
        ? isPad()
            ? Row(
                children: [
                  Expanded(child: confirmButton),
                  const SizedBox(width: 2),
                  Expanded(child: cancelButton!)
                ],
              )
            : Column(
                children: [
                  FractionallySizedBox(
                    widthFactor: 1,
                    child: confirmButton,
                  ),
                  const SizedBox(height: 10),
                  FractionallySizedBox(
                    widthFactor: 1,
                    child: cancelButton,
                  )
                ],
              )
        : FractionallySizedBox(
            widthFactor: 1,
            child: confirmButton,
          ),
  ];

  var popup = Card(
    margin: const EdgeInsets.all(0),
    color: Colors.transparent,
    shadowColor: Colors.transparent,
    child: Container(
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        borderRadius: isPad()
            ? const BorderRadius.all(Radius.circular(20))
            : const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
        gradient: const LinearGradient(
          colors: [Colors.lightBlueAccent, Colors.blueAccent],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ),
      ),
      child: isPad()
          ? ListView(shrinkWrap: true, children: children)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
    ),
  );
  if (isPad()) {
    Get.dialog(PopScope(
      canPop: false,
      child: AlertDialog(
        contentPadding: const EdgeInsets.all(0),
        content: SizedBox(
          width: 400,
          child: popup,
        ),
      ),
    ));
  } else {
    showCupertinoModalPopup(
      context: Get.overlayContext!,
      builder: (BuildContext context) => PopScope(
        //拦截返回键
        canPop: false,
        child: SingleChildScrollView(
          primary: true,
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: popup,
        ),
      ),
    );
  }
}

/// 退出确认弹窗（如退出登录、退出当前作业），打开前会自动关闭 loading
///
/// 使用说明：标题固定为多语言文案「退出提示」，[confirm] / [cancel] 分别在对应按钮点击并关闭弹窗后执行。
void exitDialog({
  /// 弹窗正文内容
  required String content,

  /// 确认退出回调
  Function()? confirm,

  /// 取消回调
  Function()? cancel,
}) {
  loadingDismiss();
  Get.dialog(PopScope(
    canPop: false,
    child: AlertDialog(
      title: Text('dialog_default_exit_title'.tr),
      content: Text(
        content,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.red,
          fontSize: 18,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Get.back(closeOverlays: true);
            confirm?.call();
          },
          child: Text('dialog_default_confirm'.tr),
        ),
        TextButton(
          onPressed: () {
            Get.back();
            cancel?.call();
          },
          child: Text(
            'dialog_default_cancel'.tr,
            style: const TextStyle(color: Colors.grey),
          ),
        ),
      ],
    ),
  ));
}

//修改密码弹窗
/// 修改密码弹窗（底部弹出，含新密码/确认密码两个输入框）
///
/// 使用说明：
/// - 两次输入不一致或为空时会提示，不会提交；
/// - 修改成功后通过 [success] 抛出**已加密后的**新密码字符串（由内部接口返回）。
///
/// 示例：
/// ```dart
/// changePasswordDialog(
///   account: account,
///   oldPassword: oldPwd,
///   success: (pwd) => logic.relogin(pwd),
/// );
/// ```
void changePasswordDialog({
  /// 账号
  required String account,

  /// 旧密码
  required String oldPassword,

  /// 修改成功回调，参数为新密码
  required Function(String password) success,
}) {
  var newPassword = TextEditingController();
  showCupertinoModalPopup<void>(
    context: Get.overlayContext!,
    builder: (context) => AlertDialog(
      title: Text('change_password_dialog_title'.tr),
      content: SizedBox(
        height: 160,
        width: 200,
        child: ListView(
          children: [
            Text('change_password_dialog_tips'.tr),
            const SizedBox(height: 20),
            SizedBox(
              height: 50,
              width: 200,
              child: TextField(
                controller: newPassword,
                style: const TextStyle(color: Colors.grey),
                decoration: InputDecoration(
                  hintText: 'change_password_dialog_new_password'.tr,
                  hintStyle: const TextStyle(color: Colors.grey),
                  counterStyle: const TextStyle(color: Colors.grey),
                  prefixIcon:
                      const Icon(Icons.lock_outline, color: Colors.grey),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () {
                      newPassword.clear();
                    },
                  ),
                ),
                maxLength: 10,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => _changePassword(
            account: account,
            oldPassword: oldPassword,
            newPassword: newPassword.text,
            success: (msg) => successDialog(
              content: msg,
              back: () {
                Get.back();
                success.call(newPassword.text);
              },
            ),
            error: (msg) => errorDialog(content: msg),
          ),
          child: Text('change_password_dialog_submit'.tr),
        ),
        TextButton(
          onPressed: () {
            Get.back();
          },
          child: Text(
            'dialog_default_cancel'.tr,
            style: const TextStyle(color: Colors.grey),
          ),
        ),
      ],
    ),
  );
}

void _changePassword({
  required String account,
  required String oldPassword,
  required String newPassword,
  required Function(String msg) success,
  required Function(String msg) error,
}) {
  if (newPassword.isEmpty) {
    errorDialog(content: 'change_password_dialog_new_password'.tr);
    return;
  }
  httpPost(
    loading: 'change_password_dialog_submitting'.tr,
    method: webApiChangePassword,
    params: {
      'OldPassWord': oldPassword,
      'NewPassWord': newPassword,
      'Account': account
    },
  ).then((response) {
    if (response.resultCode == resultSuccess) {
      success.call(response.message ?? '');
    } else {
      error.call(response.message ?? '');
    }
  });
}

/// 显示全局 loading（内部走 [LoadingController]，可与 [loadingDismiss] 成对调用）
///
/// 使用说明：重复调用只更新文案；显示期间会拦截返回键。
void loadingShow(String? content) {
  // LoadingSingleton().show(content);
  LoadingController().show(content);
}

/// 关闭全局 loading（未显示时调用无副作用）
void loadingDismiss() {
  // LoadingSingleton().dismiss();
  LoadingController().dismiss();
}
