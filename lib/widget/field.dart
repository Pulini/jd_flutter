import 'package:flutter/material.dart';

/// 登录/表单风格输入框（白字、左侧图标、无边框，用于深色背景页面）
///
/// 使用说明：
/// - 基于 [TextFormField]，可直接放入 `Form` 中配合 [validator] 做校验；
/// - [hint] 同时作为 label 文本使用；
/// - 文字/图标颜色固定为白色，需放在深色背景上使用。
///
/// 示例：
/// ```dart
/// LoginField(
///   controller: accountController,
///   hint: '账号',
///   prefixIcon: Icons.person,
///   validator: (v) => (v ?? '').isEmpty ? '请输入账号' : null,
/// )
/// ```
class LoginField extends StatelessWidget {
  /// 文本控制器，用于读写输入内容
  final TextEditingController? controller;

  /// 提示文字，同时作为输入框 label
  final String hint;

  /// 左侧图标
  final IconData prefixIcon;

  /// 键盘类型（数字、文本等）
  final TextInputType? keyboardType;

  /// 是否密文显示（密码输入），默认 false
  final bool obscureText;

  /// 右侧自定义控件，如清除按钮、验证码按钮
  final Widget? suffix;

  /// 键盘回车键行为（如 next、done）
  final TextInputAction? textInputAction;

  /// 输入校验器，返回非 null 文本时表示校验不通过
  final FormFieldValidator<String>? validator;

  /// 输入内容变化回调
  final ValueChanged<String>? onChanged;

  /// 创建表单输入框
  const LoginField({
    super.key,
    this.controller,
    required this.hint,
    required this.prefixIcon,
    this.keyboardType,
    this.obscureText = false,
    this.suffix,
    this.textInputAction,
    this.validator,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      textInputAction: textInputAction,
      validator: validator,
      style: const TextStyle(color: Colors.white),
      onChanged: onChanged,
      decoration: InputDecoration(
        hintStyle: const TextStyle(color: Colors.white),
        counterStyle: const TextStyle(color: Colors.white),
        prefixIcon: Icon(prefixIcon, size: 20, color: Colors.white),
        suffixIcon: suffix,
        labelStyle: const TextStyle(color: Colors.white),
        label: Text(hint),
      ),
    );
  }
}
