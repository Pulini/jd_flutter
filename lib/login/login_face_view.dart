import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/field.dart';

/// 人脸登录面板（由登录页 `LoginPick` 内嵌使用）
///
/// 使用说明：
/// - 识别成功（拿到绑定手机号）后通过 [login] 抛给外层执行登录；
/// - [longClick] 为长按回调（通常长按切换到其他登录方式或打开设置）；
/// - 本控件只负责识别与表单交互，不做登录请求。
///
/// 示例：
/// ```dart
/// FaceLoginWidget(
///   login: (phone) => logic.loginByPhone(phone),
///   longClick: () => showLoginPick(),
/// )
/// ```
class FaceLoginWidget extends StatefulWidget {
  /// 识别成功回调，参数为识别到的手机号
  final Function(String phone) login;

  /// 长按回调
  final Function() longClick;

  /// 创建人脸登录面板
  const FaceLoginWidget({
    super.key,
    required this.login,
    required this.longClick,
  });

  @override
  State<FaceLoginWidget> createState() => _FaceLoginWidgetState();
}

/// 人脸登录页状态：调用摄像头/人脸识别并回传识别到的手机号用于登录
class _FaceLoginWidgetState extends State<FaceLoginWidget> {
  final phoneController =
      TextEditingController(text: spGet(spSaveLoginFace) ?? '');

  void _login() {
    hideKeyBoard();
    String phone = phoneController.text;
    if (phone.isEmpty) {
      errorDialog(content: 'login_tips_phone'.tr);
      return;
    }
    widget.login.call(phone);
  }

  @override
  Widget build(BuildContext context) => Wrap(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(15)),
              color: isTestUrl() ? Colors.teal : Colors.blueAccent,
            ),
            margin: const EdgeInsets.all(5),
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                LoginField(
                  controller: phoneController,
                  hint: 'login_hint_phone'.tr,
                  prefixIcon: Icons.phone_android,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 45,
                  child: CombinationButton(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.blueAccent,
                    text: 'login'.tr,
                    click: () => _login(),
                    longClick: () => widget.longClick.call(),
                  ),
                )
              ],
            ),
          )
        ],
      );

  @override
  void dispose() {
    phoneController.dispose();
    super.dispose();
  }
}
