import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:jd_flutter/utils/extension_util.dart';

/// 通用文本输入框（灰底圆角，右侧默认带清除按钮）
///
/// 使用说明：
/// - [controller] 为空时内部自建控制器并用 [initStr] 初始化，销毁时自动释放；
///   外部传入的 controller 由调用方自行释放；
/// - [readOnly] 与 [isEnable] 区别：`readOnly` 仍可聚焦/复制但不可编辑，`isEnable=false` 整体禁用；
/// - [myIcon] 可替换默认的清除图标（如放大镜、扫码图标），配合 [onIconTap] 处理点击。
///
/// 示例：
/// ```dart
/// EditText(
///   hint: '请输入件号',
///   controller: codeController,
///   onChanged: (v) => logic.search(v),
/// )
/// ```
class EditText extends StatefulWidget {
  /// 创建文本输入框
  const EditText({
    super.key,
    this.hint,
    this.initStr = '',
    this.hasFocus = false,
    this.controller,
    this.onChanged,
    this.isEnable = true,
    this.hasClose = true,
    this.readOnly = false, // 新增：控制是否可输入
    this.onIconTap, // 新增：清除按钮点击事件
    this.myIcon,
  });

  /// 初始文本，仅在未传 [controller] 时生效
  final String? initStr;

  /// 是否自动获取焦点（弹出键盘），默认 false
  final bool hasFocus;

  /// 是否可编辑（false 时整体禁用），默认 true
  final bool isEnable;

  /// 是否显示右侧图标按钮，默认 true
  final bool hasClose;

  /// 输入框 label 提示文字
  final String? hint;

  /// 文本变化回调，参数为当前文本
  final Function(String v)? onChanged;

  /// 外部文本控制器，传入后由调用方负责 dispose
  final TextEditingController? controller;

  /// 是否只读（不可编辑但仍可聚焦复制），默认 false
  final bool readOnly;

  /// 右侧图标点击回调（默认图标为清除）
  final VoidCallback? onIconTap;

  /// 自定义右侧图标，为空时显示默认清除图标
  final Widget? myIcon;

  @override
  State<EditText> createState() => _EditTextState();
}

class _EditTextState extends State<EditText> {
  late TextEditingController _controller;
  FocusNode? _focusNode;

  @override
  void initState() {
    super.initState();
    _controller =
        widget.controller ?? TextEditingController(text: widget.initStr);
    if (widget.hasFocus) {
      _focusNode = FocusNode()..requestFocus();
    }
  }

  @override
  void dispose() {
    // 只有当我们自己创建controller时才需要dispose
    if (widget.controller == null) {
      _controller.dispose();
    }
    _focusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(5),
      height: 40,
      child: TextField(
        enabled: widget.isEnable,
        controller: _controller,
        onChanged: (v) {
          widget.onChanged?.call(v);
        },
        focusNode: _focusNode,
        readOnly: widget.readOnly, // 核心：只读模式
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.only(
            top: 0,
            bottom: 0,
            left: 10,
            right: 10,
          ),
          filled: true,
          fillColor: Colors.grey[300],
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(
              color: Colors.transparent,
            ),
          ),
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
          labelText: widget.hint,
          labelStyle: const TextStyle(color: Colors.black54),
          suffixIcon: widget.hasClose
              ? IconButton(
            icon: widget.myIcon ??
                const Icon(Icons.close, color: Colors.grey),
            onPressed: () {
              widget.onChanged?.call('');
              _controller.clear();
              widget.onIconTap?.call(); // 触发外部回调
            },
          )
              : null,
        ),
      ),
    );
  }
}

/// 小数/整数数量输入框（自动格式化、超上限自动截断、可选重置与清除）
///
/// 使用说明：
/// - [hasDecimal] 为 true 允许输入小数点，false 仅允许整数；
/// - 输入值超过 [max] 时会自动回写为 [max] 并回调 [max]；
/// - [resetQty] 不为 0 时，左侧显示重置按钮，点击回填为 [resetQty] 并回调；
/// - 输入过程会实时格式化为 `toShowString()` 的形式（去除多余小数 0）。
///
/// 示例：
/// ```dart
/// NumberDecimalEditText(
///   hint: '数量',
///   max: 999.99,
///   resetQty: 1,
///   onChanged: (v) => qty = v,
/// )
/// ```
class NumberDecimalEditText extends StatefulWidget {
  /// 创建小数数量输入框
  const NumberDecimalEditText({
    super.key,
    this.hasDecimal = true,
    this.max = double.infinity,
    this.initQty = 0.0,
    this.hint,
    this.helperText,
    this.hasFocus = false,
    this.resetQty = 0,
    this.onChanged,
    this.controller,
    this.inputEnable = true,
  });

  /// 输入框 label 提示文字
  final String? hint;

  /// 输入框下方的辅助说明文字
  final String? helperText;

  /// 是否允许小数，false 时仅允许整数
  final bool hasDecimal;

  /// 允许的最大值，超出会被自动截断，默认 `double.infinity`
  final double? max;

  /// 初始值，仅在未传 [controller] 时生效
  final double? initQty;

  /// 是否自动获取焦点，默认 false
  final bool hasFocus;

  /// 重置按钮回填值，为 0 时不显示重置按钮
  final double resetQty;

  /// 数值变化回调，清空时回调 0
  final Function(double)? onChanged;

  /// 外部文本控制器，传入后由调用方负责 dispose
  final TextEditingController? controller;

  /// 是否可输入，false 时禁用，默认 true
  final bool? inputEnable;

  @override
  State<NumberDecimalEditText> createState() => _NumberDecimalEditTextState();
}

class _NumberDecimalEditTextState extends State<NumberDecimalEditText> {
  late TextEditingController _controller;
  FocusNode? _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ??
        TextEditingController(text: widget.initQty?.toShowString() ?? '');
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: _controller.text.length),
    );

    if (widget.hasFocus) {
      _focusNode = FocusNode()..requestFocus();
    }
  }

  @override
  void dispose() {
    // 只有当我们自己创建controller时才需要dispose
    if (widget.controller == null) {
      _controller.dispose();
    }
    _focusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      margin: const EdgeInsets.all(5),
      child: TextField(
        enabled: widget.inputEnable,
        keyboardType: TextInputType.number,
        inputFormatters: [
          widget.hasDecimal
              ? FilteringTextInputFormatter.allow(RegExp('[0-9.]')) //数字包括小数
              : FilteringTextInputFormatter.digitsOnly,
        ],
        focusNode: _focusNode,
        controller: _controller,
        onChanged: (v) {
          if (!v.endsWith('.') && !v.hasTrailingZero()) {
            if (double.tryParse(v) != null && v.toDoubleTry() > widget.max!) {
              if (widget.controller != null) {
                widget.controller!.text = widget.max.toShowString();
                widget.controller!.selection = TextSelection.fromPosition(
                  TextPosition(offset: widget.controller!.text.length),
                );
              } else {
                _controller.text = widget.max.toShowString();
                _controller.selection = TextSelection.fromPosition(
                  TextPosition(offset: _controller.text.length),
                );
              }
              widget.onChanged?.call(widget.max!);
            } else {
              if (widget.controller != null) {
                widget.controller!.text = v.toDoubleTry().toShowString();
                widget.controller!.selection = TextSelection.fromPosition(
                  TextPosition(offset: widget.controller!.text.length),
                );
              } else {
                _controller.text = v.toDoubleTry().toShowString();
                _controller.selection = TextSelection.fromPosition(
                  TextPosition(offset: _controller.text.length),
                );
              }
              widget.onChanged?.call(v.toDoubleTry());
            }
          }
        },
        decoration: InputDecoration(
          helperText: widget.helperText,
          helperStyle: const TextStyle(color: Colors.blueAccent),
          contentPadding: const EdgeInsets.only(
            top: 0,
            bottom: 0,
            left: 10,
            right: 10,
          ),
          filled: true,
          fillColor: Colors.grey[300],
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(
              color: Colors.transparent,
            ),
          ),
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
          labelText: widget.hint,
          labelStyle: const TextStyle(color: Colors.black54),
          prefixIcon: widget.resetQty != 0
              ? IconButton(
            onPressed: () {
              widget.controller == null
                  ? _controller.text = widget.resetQty.toShowString()
                  : widget.controller?.text =
                  widget.resetQty.toShowString();
              widget.onChanged?.call(widget.resetQty);
            },
            icon: const Icon(
              Icons.replay_circle_filled,
              color: Colors.blue,
            ),
          )
              : null,
          suffixIcon: IconButton(
            icon: const Icon(Icons.close, color: Colors.grey),
            onPressed: () {
              widget.controller == null
                  ? _controller.clear()
                  : widget.controller?.clear();
              widget.onChanged?.call(0);
            },
          ),
        ),
      ),
    );
  }
}

/// 整数输入框（仅数字、可选清除按钮）
///
/// 使用说明：
/// - 只允许输入 0-9 数字，无小数；
/// - 需要小数或上限控制请使用 [NumberDecimalEditText]；
/// - [onChanged] 回调的是原始字符串，为空时为 ''。
///
/// 示例：
/// ```dart
/// NumberEditText(
///   hint: '打印份数',
///   initQty: 1,
///   onChanged: (v) => copies = v,
/// )
/// ```
class NumberEditText extends StatefulWidget {
  /// 创建整数输入框
  const NumberEditText({
    super.key,
    this.hint,
    this.hasFocus = false,
    this.showClean = true,
    this.onChanged,
    this.initQty,
    this.controller,
  });

  /// 是否自动获取焦点，默认 false
  final bool hasFocus;

  /// 是否显示右侧清除按钮，默认 true
  final bool showClean;

  /// 输入框 label 提示文字
  final String? hint;

  /// 初始整数值，仅在未传 [controller] 时生效
  final int? initQty;

  /// 文本变化回调，参数为当前文本（清空后为 ''）
  final Function(String)? onChanged;

  /// 外部文本控制器，传入后由调用方负责 dispose
  final TextEditingController? controller;

  @override
  State<NumberEditText> createState() => _NumberEditTextState();
}

class _NumberEditTextState extends State<NumberEditText> {
  late TextEditingController _controller;
  FocusNode? _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ??
        TextEditingController(
            text: widget.initQty == null ? '' : widget.initQty.toString());
    if (widget.hasFocus) {
      _focusNode = FocusNode()..requestFocus();
    }
  }

  @override
  void dispose() {
    // 只有当我们自己创建controller时才需要dispose
    if (widget.controller == null) {
      _controller.dispose();
    }
    _focusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      margin: const EdgeInsets.all(5),
      child: TextField(
        focusNode: _focusNode,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        controller: _controller,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.only(
            top: 0,
            bottom: 0,
            left: 10,
            right: 10,
          ),
          filled: true,
          fillColor: Colors.grey[300],
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(
              color: Colors.transparent,
            ),
          ),
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
          labelText: widget.hint,
          labelStyle: const TextStyle(color: Colors.black54),
          suffixIcon: widget.showClean
              ? IconButton(
            icon: const Icon(Icons.close, color: Colors.grey),
            onPressed: () {
              _controller.clear();
              widget.onChanged?.call('');
            },
          )
              : Container(),
        ),
      ),
    );
  }
}
