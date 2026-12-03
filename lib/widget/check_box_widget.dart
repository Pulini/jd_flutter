import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/utils/utils.dart';


/// 带文字标签的勾选框（支持状态本地持久化）
///
/// 使用说明：
/// - [needSave] 为 true 时，勾选状态会以 `当前路由/name` 为 key 存到本地，下次进入页面自动恢复；
/// - [value] 为外部传入值，当外部值变化时内部状态会跟随刷新（build 时同步）；
/// - [isEnabled] 为 false 时仅展示、点击无效。
///
/// 示例：
/// ```dart
/// CheckBox(
///   name: '只看异常',
///   value: onlyAbnormal,
///   onChanged: (checked) => setState(() => onlyAbnormal = checked),
/// )
/// ```
class CheckBox extends StatefulWidget {
  /// 勾选状态变化回调，参数为最新的勾选值
  final Function(bool isChecked) onChanged;

  /// 勾选框右侧文字，同时作为本地持久化的 key 一部分
  final String name;

  /// 当前勾选值（外部控制值，变化时同步到内部状态）
  final bool value;

  /// 是否可用，false 时置灰且点击无效，默认 true
  final bool? isEnabled;

  /// 是否把勾选状态持久化到本地，默认 true
  final bool? needSave;

  /// 创建勾选框
  const CheckBox({
    super.key,
    required this.onChanged,
    required this.name,
    required this.value,
    this.isEnabled = true,
    this.needSave = true,
  });

  @override
  State<CheckBox> createState() => _CheckBoxState();
}

class _CheckBoxState extends State<CheckBox> {
  var isChecked = false;

  @override
  void initState() {
    super.initState();
    if (widget.needSave == true) {
      isChecked =
          spGet('${Get.currentRoute}/${widget.name}') ?? widget.value ?? false;
    } else {
      isChecked = widget.value;
    }
  }

  void _checked(bool checked) {
    if (widget.isEnabled == true) {
      isChecked = checked;
      if (widget.needSave == true) {
        spSave('${Get.currentRoute}/${widget.name}', isChecked);
      }
      widget.onChanged.call(isChecked);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isChecked != widget.value) {
      isChecked = widget.value;
      if (widget.needSave == true) {
        spSave('${Get.currentRoute}/${widget.name}', isChecked);
      }
    }
    return Padding(
      padding: const EdgeInsets.only(left: 10, right: 10),
      child: GestureDetector(
        onTap: () => _checked(!isChecked),
        child: Row(
          children: [
            Checkbox(
              activeColor: widget.isEnabled == true ? Colors.blue : Colors.grey,
              visualDensity: const VisualDensity(
                horizontal: VisualDensity.minimumDensity,
              ),
              value: isChecked,
              onChanged: (v) => _checked(v!),
            ),
            Text(
              widget.name,
              style: TextStyle(
                color: widget.isEnabled == true ? Colors.black : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}