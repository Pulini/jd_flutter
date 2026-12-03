import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/utils/utils.dart';

/// 带文字标签的开关按钮（左右布局，支持状态本地持久化）
///
/// 使用说明：
/// - [value] 传 null 为“非受控”模式：使用本地保存值/默认 false，并在切换时持久化；
/// - [value] 传非 null 为“受控”模式：完全由外部值决定，切换时不会写本地缓存；
/// - [needSave] 为 false 时不读写本地缓存。
///
/// 示例：
/// ```dart
/// SwitchButton(
///   name: '打印备注行',
///   value: null,
///   onChanged: (checked) => printRemark = checked,
/// )
/// ```
class SwitchButton extends StatefulWidget {
  /// 开关状态变化回调，参数为最新的开关值
  final Function(bool isChecked) onChanged;

  /// 开关左侧文字，同时作为本地持久化的 key 一部分
  final String name;

  /// 外部控制的开关值；为 null 时使用内部状态并持久化
  final bool? value;

  /// 是否可用，false 时开关不可点击，默认 true
  final bool? isEnabled;

  /// 是否把开关状态持久化到本地，默认 true
  final bool? needSave;

  /// 创建开关按钮
  const SwitchButton({
    super.key,
    required this.onChanged,
    required this.name,
    this.value,
    this.isEnabled = true,
    this.needSave = true,
  });

  @override
  State<SwitchButton> createState() => _SwitchButtonState();
}

class _SwitchButtonState extends State<SwitchButton> {
  var isChecked = false;

  @override
  void initState() {
    super.initState();
    if (widget.value == null) {
      if (widget.needSave == true) {
        var initialValue = spGet('${Get.currentRoute}/${widget.name}') ??
            widget.value ??
            false;
        if (isChecked != initialValue) {
          isChecked = initialValue;
        }
        widget.onChanged.call(isChecked);
      }
    } else {
      isChecked = widget.value!;
    }
  }

  void _select(bool checked) {
    if (widget.isEnabled == true && isChecked != checked) {
      setState(() {
        isChecked = checked;
        widget.onChanged.call(isChecked);
        if (widget.value == null && widget.needSave == true) {
          spSave('${Get.currentRoute}/${widget.name}', isChecked);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      margin: const EdgeInsets.all(5),
      padding: const EdgeInsets.only(left: 10),
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            widget.name,
            style: const TextStyle(color: Colors.black),
          ),
          Switch(
            thumbIcon: WidgetStateProperty.resolveWith<Icon>(
              (Set<WidgetState> states) {
                if (states.contains(WidgetState.selected)) {
                  return const Icon(Icons.check);
                }
                return const Icon(Icons.close);
              },
            ),
            value: isChecked,
            onChanged: widget.isEnabled == true ? _select : null,
          ),
        ],
      ),
    );
  }
}
