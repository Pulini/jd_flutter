import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/utils/utils.dart';

/// 下拉选择列表（[Spinner]）的数据控制器
///
/// 使用说明：
/// - 创建时若 [saveKey] 非空，会从本地读取上次选择并自动定位到对应下标；
/// - [dataList] 为空时安全兜底（不抛越界异常），[Spinner] 会显示占位符；
/// - 用户切换选项后：写入本地缓存（[saveKey] 非空时）→ 回调 [onChanged]。
///
/// 示例：
/// ```dart
/// final printerController = SpinnerController(
///   saveKey: 'select_printer',
///   dataList: printerNames,
///   onChanged: (index) => logic.selectPrinter(index),
/// );
/// ```
class SpinnerController {
  /// 当前选中项的文字（响应式，可配合 `Obx` 使用）
  var select = ''.obs;

  /// 当前选中项在 [dataList] 中的下标
  var selectIndex = 0;

  /// 本地缓存的 key，为空表示不持久化
  String? saveKey;

  /// 候选项文字列表
  var dataList = <String>[];

  /// 用户手动切换选项后的回调，参数为新下标
  final Function(int)? onChanged;

  /// 控制器初始化完成（已确定初始选中项）后的回调，参数为初始下标
  final Function(int)? onSelected;

  late final List<DropdownMenuItem<String>> _items;

  /// 创建下拉控制器
  ///
  /// [saveKey] 本地缓存 key；[dataList] 候选项；[onChanged] 切换回调；[onSelected] 初始化回调。
  SpinnerController({
    this.saveKey,
    required this.dataList,
    this.onChanged,
    this.onSelected,
  }) {
    _items = dataList
        .map<DropdownMenuItem<String>>(
            (v) => DropdownMenuItem<String>(value: v, child: Text(v)))
        .toList(growable: false);
    // 空列表保护：未保存任何历史时下拉无选项，避免 dataList[0] 越界
    if (dataList.isEmpty) {
      select.value = '';
      selectIndex = 0;
      return;
    }
    selectIndex = getSave();
    select.value = dataList[selectIndex];
    onSelected?.call(selectIndex);
  }

  /// 读取本地缓存的上次选中下标，未命中时回退到当前 [selectIndex]
  int getSave() {
    var select = selectIndex;
    if (saveKey != null && saveKey!.isNotEmpty) {
      var save = spGet(saveKey!);
      if (save != null && save.isNotEmpty) {
        var index = dataList.indexOf(save);
        if (index != -1) select = index;
      }
    }
    return select;
  }

  /// 切换选中项：更新 [select]/[selectIndex]，按需写缓存并触发 [onChanged]
  void changeSelected(String? value) {
    if (value != null && value.isNotEmpty) {
      select.value = value;
      var index = dataList.indexOf(value);
      if (index != -1) {
        selectIndex = index;
        if (saveKey != null && saveKey?.isNotEmpty == true) {
          spSave(saveKey!, value);
        }
      }
      onChanged?.call(selectIndex);
    }
  }
}

/// 下拉列表控件（圆角灰底样式，依赖 [SpinnerController] 驱动数据与状态）
///
/// 使用说明：
/// - 必须传入已初始化的 [SpinnerController]；
/// - `controller.dataList` 为空时显示占位符「—」，不会渲染异常的 `DropdownButton`；
/// - 选中变化由控制器内部处理（缓存 + [SpinnerController.onChanged]），无需额外监听。
///
/// 示例：
/// ```dart
/// Spinner(controller: printerController)
/// ```
class Spinner extends StatelessWidget {
  /// 下拉数据与选中状态控制器
  final SpinnerController controller;

  /// 创建下拉列表
  const Spinner({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    // 空数据时不渲染 DropdownButton（value 无法匹配空 items），显示占位
    if (controller.dataList.isEmpty) {
      return Container(
        height: 40,
        margin: const EdgeInsets.all(5),
        padding: const EdgeInsets.only(left: 10, right: 5),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: Text('—', style: TextStyle(color: Colors.grey)),
        ),
      );
    }
    return Container(
      height: 40,
      margin: const EdgeInsets.all(5),
      padding: const EdgeInsets.only(left: 10, right: 5),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Obx(() => DropdownButton<String>(
            isExpanded: true,
            value: controller.select.value,
            underline: const SizedBox.shrink(),
            onChanged: (String? value) => controller.changeSelected(value),
            items: controller._items,
          )),
    );
  }
}
