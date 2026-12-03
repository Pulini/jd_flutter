import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/field.dart';

/// 机台登录面板（机台号 + 密码，由登录页内嵌使用）
///
/// 使用说明：表单非空校验通过后通过 [login] 把机台号与密码抛给外层发起登录；
/// [longClick] 为长按回调；本控件不做网络请求。
///
/// 示例：
/// ```dart
/// MachineLoginWidget(
///   login: (machine, pwd) => logic.loginByMachine(machine, pwd),
///   longClick: () => showLoginPick(),
/// )
/// ```
class MachineLoginWidget extends StatefulWidget {
  /// 登录回调，参数为机台号与密码
  final Function(String machine, String password) login;

  /// 长按回调
  final Function() longClick;

  /// 创建机台登录面板
  const MachineLoginWidget({
    super.key,
    required this.login,
    required this.longClick,
  });

  @override
  State<MachineLoginWidget> createState() => _MachineLoginWidgetState();
}

/// 机台登录页状态：机台号 + 密码表单校验与登录触发
class _MachineLoginWidgetState extends State<MachineLoginWidget> {
  final machineController = TextEditingController(text:  spGet(spSaveLoginMachine) ?? '');
  final passwordController = TextEditingController();
  var obscurePassword = true.obs;

  void _login() {
    hideKeyBoard();
    var machine = machineController.text;
    var password = passwordController.text;
    if (machine.isEmpty) {
      errorDialog(content: 'login_tips_machine'.tr);
      return;
    }
    if (password.isEmpty) {
      errorDialog(content: 'login_tips_password'.tr);
      return;
    }
    widget.login.call(machine, password);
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
                  controller: machineController,
                  hint: 'login_hint_machine'.tr,
                  prefixIcon: Icons.precision_manufacturing,
                ),
                const SizedBox(height: 16),
                Obx(() => LoginField(
                      controller: passwordController,
                      hint: 'login_hint_password'.tr,
                      prefixIcon: Icons.lock_outline,
                      obscureText: obscurePassword.value,
                      suffix: IconButton(
                        icon: Icon(
                          obscurePassword.value
                              ? Icons.visibility_off
                              : Icons.visibility,
                          size: 20,
                          color: Colors.white,
                        ),
                        onPressed: () =>
                            obscurePassword.value = !obscurePassword.value,
                      ),
                    )),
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
    machineController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}
