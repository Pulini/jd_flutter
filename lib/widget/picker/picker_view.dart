import 'package:flutter_auto_size_text/flutter_auto_size_text.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:marquee/marquee.dart';

import 'picker_item.dart';

/// 日期选择控件：左侧显示当前日期，右侧按钮弹出系统日期选择器
///
/// 使用说明：
/// - 依赖 [DatePickerController]（其中定义了 `pickDate` / `firstDate` / `lastDate` 与按钮文案）；
/// - 选择结果会写回控制器（`select(date)`），日期文本跟随 `pickDate` 自动刷新（内部 `Obx`）；
/// - 可在控制器里设置最小/最大可选日期；按钮颜色随 `enable` 变化（不可用时置灰）。
///
/// 示例：
/// ```dart
/// DatePicker(pickerController: DatePickerController(buttonName: '选择'))
/// ```
class DatePicker extends StatelessWidget {
  /// 创建日期选择控件
  const DatePicker({
    super.key,
    required this.pickerController,
    this.height = 40,
    this.margin = 5,
    this.bkgColor = Colors.black12,
  });

  /// 日期选择控制器（保存选中日期与可选区间）
  final DatePickerController pickerController;

  /// 控件高度，默认 40
  final double height;

  /// 外边距，默认 5（同时影响内边距）
  final double margin;

  /// 背景色，默认 `Colors.black12`
  final Color bkgColor;

  void _showOptions() {
    showDatePicker(
      locale: Get.locale,
      context: Get.overlayContext!,
      //起始时间
      initialDate: pickerController.pickDate.value,
      //最小可以选日期
      firstDate: pickerController.firstDate,
      //最大可选日期
      lastDate: pickerController.lastDate,
    ).then((date) {
      if (date != null) {
        pickerController.select(date);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      margin: EdgeInsets.all(margin),
      padding: EdgeInsets.only(
        left: 10,
        top: margin > 0 ? margin - 2 : 0,
        bottom: margin > 0 ? margin - 2 : 0,
        right: margin > 0 ? margin - 2 : 0,
      ),
      decoration: BoxDecoration(
        color: bkgColor,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Obx(() => Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                getDateYMD(time: pickerController.pickDate.value),
                style: const TextStyle(color: Colors.black),
              ),
              CombinationButton(
                hasPadding: false,
                text: pickerController.buttonName ??
                    pickerController.getButtonName(),
                click: () => _showOptions(),
                backgroundColor:
                    pickerController.enable.value ? Colors.blue : Colors.grey,
              ),
            ],
          )),
    );
  }
}

var _titleButtonCancel = TextButton(
  onPressed: () => Get.back(),
  child: Text(
    'dialog_default_cancel'.tr,
    style: const TextStyle(
      color: Colors.grey,
      fontSize: 20,
    ),
  ),
);

/// 单列滚轮选择控件：点击按钮弹出底部选择面板（带搜索、取消/确定）
///
/// 使用说明：
/// - 依赖 [OptionsPickerController]（提供候选数据、缓存 key、`select(index)` 回调）；
/// - 构造时会调用 `pickerController.getData()` 拉取/初始化候选数据，因此**必须在 build 阶段之外缓存实例**，
///   避免每次重建都重复请求；
/// - 面板内支持搜索过滤（`picker_search` 占位文案）、滚轮选择后会记住上次选择（控制器内持久化）；
/// - `enable` 为 false 时点击不弹面板，按钮置灰。
///
/// 示例：
/// ```dart
/// final supplierPicker = OptionsPickerController<PickerSapSupplier>(
///   getData: (list) => api.getSuppliers(list),
///   saveKey: 'supplier',
/// );
/// // ...
/// OptionsPicker(pickerController: supplierPicker)
/// ```
class OptionsPicker extends StatelessWidget {
  /// 创建单列滚轮选择控件
  OptionsPicker({
    super.key,
    required this.pickerController,
    this.height = 40,
    this.margin = 5,
    this.bkgColor = Colors.black12,
  }) {
    pickerController.getData();
  }

  /// 选项选择控制器
  final OptionsPickerController pickerController;

  /// 控件高度，默认 40
  final double height;

  /// 外边距，默认 5
  final double margin;

  /// 背景色，默认 `Colors.black12`
  final Color bkgColor;

  void _showOptions() {
    if (pickerController.enable.value == false) return;
    if (pickerController.pickerItems.isNotEmpty) {
      //创建选择器控制器
      var controller = FixedExtentScrollController(
        initialItem: pickerController.getSave(),
      );

      var titleSearch = Expanded(
        child: CupertinoSearchTextField(
          controller: TextEditingController(text: pickerController.searchText),
          decoration: BoxDecoration(
            color: Colors.white54,
            borderRadius: BorderRadius.circular(20),
          ),
          placeholder: 'picker_search'.tr,
          onChanged: (String value) => pickerController.search(value),
        ),
      );

      var titleButtonConfirm = TextButton(
        onPressed: () {
          if (pickerController.pickerItems.isEmpty) return;
          pickerController.select(controller.selectedItem);
          Get.back();
        },
        child: Text(
          'dialog_default_confirm'.tr,
          style: const TextStyle(
            color: Colors.blueAccent,
            fontSize: 20,
          ),
        ),
      );

      showPopup(
        Column(
          children: [
            Container(
              height: 80,
              color: Colors.grey[200],
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _titleButtonCancel,
                  titleSearch,
                  titleButtonConfirm,
                ],
              ),
            ),
            Obx(() => Expanded(
                  child: getCupertinoPicker(
                    items: pickerController.pickerItems.map((data) {
                      return Center(child: Text(data.toShow()));
                    }).toList(),
                    controller: controller,
                  ),
                )),
          ],
        ),
      );
    } else {
      pickerController.getData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      margin: EdgeInsets.all(margin),
      padding: EdgeInsets.only(
        left: 10,
        top: margin > 0 ? margin - 2 : 0,
        bottom: margin > 0 ? margin - 2 : 0,
        right: margin > 0 ? margin - 2 : 0,
      ),
      decoration: BoxDecoration(
        color: bkgColor,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Obx(() => Expanded(
                child: AutoSizeText(
                  pickerController.loadingError.isEmpty
                      ? pickerController.selectedName.value
                      : pickerController.loadingError.value,
                  style: const TextStyle(color: Colors.black),
                  maxLines: 2,
                  minFontSize: 8,
                  maxFontSize: 16,
                ),
              )),
          Obx(() => SizedBox(
                height: 35,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.only(left: 10, right: 10),
                    backgroundColor: pickerController.pickerItems.isEmpty
                        ? Colors.red
                        : pickerController.enable.value
                            ? Colors.blue
                            : Colors.grey,
                    foregroundColor: pickerController.pickerItems.isEmpty
                        ? Colors.orange
                        : Colors.greenAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  onPressed: () => _showOptions(),
                  child: Text(
                    pickerController.pickerItems.isNotEmpty
                        ? pickerController.buttonName ??
                            pickerController.getButtonName()
                        : 'picker_refresh'.tr,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ))
        ],
      ),
    );
  }
}

/// 二级联动滚轮选择控件（左右两列：主项 → 子项）
///
/// 使用说明：
/// - 依赖 [LinkOptionsPickerController]，数据项需实现 `LinkPickerItem`（提供 `subList()`）；
/// - 构造时调用 `getData()` 初始化数据，实例需在 build 外缓存（同 [OptionsPicker]）；
/// - 搜索时会同时把两列滚动位置归零；确认时通过 `select(主项下标, 子项下标)` 回写控制器；
/// - 未选子项时通常只取主项，具体取值逻辑由控制器决定。
///
/// 示例：
/// ```dart
/// LinkOptionsPicker(pickerController: factoryWarehousePicker)
/// ```
class LinkOptionsPicker extends StatelessWidget {
  /// 创建二级联动选择控件
  LinkOptionsPicker({
    super.key,
    required this.pickerController,
    this.height = 40,
    this.margin = 5,
    this.bkgColor = Colors.black12,
  }) {
    pickerController.getData();
  }

  /// 二级联动选择控制器
  final LinkOptionsPickerController pickerController;

  /// 控件高度，默认 40
  final double height;

  /// 外边距，默认 5
  final double margin;

  /// 背景色，默认 `Colors.black12`
  final Color bkgColor;

  Widget _pickerText(PickerItem data) => _PickerItemText(data: data);

  void _showOptions() {
    if (pickerController.enable.value == false) return;
    if (pickerController.pickerItems1.isNotEmpty) {
      var select = pickerController.getSave();
      //创建选择器控制器
      var controller1 = FixedExtentScrollController(initialItem: select[0]);
      var controller2 = FixedExtentScrollController(initialItem: select[1]);

      var titleSearch = Expanded(
        child: CupertinoSearchTextField(
          controller: TextEditingController(text: pickerController.searchText),
          decoration: BoxDecoration(
            color: Colors.white54,
            borderRadius: BorderRadius.circular(20),
          ),
          placeholder: 'picker_search'.tr,
          onChanged: (String value) {
            controller1.jumpToItem(0);
            controller2.jumpToItem(0);
            pickerController.search(value);
          },
        ),
      );

      var titleButtonConfirm = TextButton(
        onPressed: () {
          if (pickerController.pickerItems1.isEmpty) return;
          pickerController.select(
              controller1.selectedItem, controller2.selectedItem);
          Get.back();
        },
        child: Text(
          'dialog_default_confirm'.tr,
          style: const TextStyle(
            color: Colors.blueAccent,
            fontSize: 20,
          ),
        ),
      );

      showPopup(
        Column(
          children: [
            Container(
              height: 80,
              color: Colors.grey[200],
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _titleButtonCancel,
                  titleSearch,
                  titleButtonConfirm,
                ],
              ),
            ),
            Obx(() => Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: CupertinoPicker(
                          scrollController: controller1,
                          onSelectedItemChanged: (value) {
                            pickerController.refreshItem2(value);
                            controller2.jumpToItem(0);
                          },
                          itemExtent: 22,
                          squeeze: 1.2,
                          children: pickerController.pickerItems1.map((data) {
                            return _pickerText(data);
                          }).toList(),
                        ),
                      ),
                      Expanded(
                          child: CupertinoPicker(
                        scrollController: controller2,
                        onSelectedItemChanged: (value) {},
                        itemExtent: 22,
                        squeeze: 1.2,
                        children: pickerController.pickerItems2.map((data) {
                          return _pickerText(data);
                        }).toList(),
                      )),
                    ],
                  ),
                )),
          ],
        ),
      );
    } else {
      pickerController.getData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      margin: EdgeInsets.all(margin),
      padding: EdgeInsets.only(
        left: 10,
        top: margin > 0 ? margin - 2 : 0,
        bottom: margin > 0 ? margin - 2 : 0,
        right: margin > 0 ? margin - 2 : 0,
      ),
      decoration: BoxDecoration(
        color: bkgColor,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Obx(() => Expanded(
                child: AutoSizeText(
                  pickerController.loadingError.isEmpty
                      ? pickerController.selectedName.value
                      : pickerController.loadingError.value,
                  style: const TextStyle(color: Colors.black),
                  maxLines: 2,
                  minFontSize: 8,
                  maxFontSize: 16,
                ),
              )),
          Obx(() => SizedBox(
                height: 35,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.only(left: 10, right: 10),
                    backgroundColor: pickerController.pickerItems2.isEmpty
                        ? Colors.red
                        : pickerController.enable.value
                            ? Colors.blue
                            : Colors.grey,
                    foregroundColor: pickerController.pickerItems2.isEmpty
                        ? Colors.orange
                        : Colors.greenAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  onPressed: () => _showOptions(),
                  child: Text(
                    pickerController.pickerItems2.isNotEmpty
                        ? pickerController.buttonName ??
                            pickerController.getButtonName()
                        : 'picker_refresh'.tr,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ))
        ],
      ),
    );
  }
}

/// 选择项文字（文本超过 10 个字符时自动降到 12 号字，避免溢出）
class _PickerItemText extends StatelessWidget {
  final PickerItem data;

  const _PickerItemText({required this.data});

  @override
  Widget build(BuildContext context) {
    return Text(
      data.toShow(),
      style: TextStyle(fontSize: data.toShow().length > 10 ? 12 : 16),
    );
  }
}

/// 多选选择控件（底部弹出复选列表，支持搜索与全选状态回写）
///
/// 使用说明：
/// - 依赖 [CheckBoxPickerController]，`initState` 时会调用 `search('')` 与 `getData()` 初始化；
/// - 打开面板前会 `initSelectState()` 用已保存的选中项恢复勾选状态；
/// - 确认时把勾选项列表回写控制器，全部未选会提示（`showSnackBar`）；
/// - 目前数据项按 `PickerMesMoldingPackArea` 处理（内部包含 `isChecked` 标记）。
///
/// 示例：
/// ```dart
/// CheckBoxPicker(checkBoxController: packAreaController)
/// ```
class CheckBoxPicker extends StatefulWidget {
  /// 多选控制器（保存候选项与已选集合）
  final CheckBoxPickerController checkBoxController;

  /// 控件高度，默认 40
  final double height;

  /// 外边距，默认 5
  final double margin;

  /// 背景色，默认 `Colors.black12`
  final Color bkgColor;

  /// 创建多选控件
  const CheckBoxPicker({
    super.key,
    required this.checkBoxController,
    this.height = 40,
    this.margin = 5,
    this.bkgColor = Colors.black12,
  });

  @override
  State<CheckBoxPicker> createState() => _CheckBoxPickerState();
}

/// 多选控件状态：负责初始化数据、弹出复选面板并把勾选结果回写控制器
class _CheckBoxPickerState extends State<CheckBoxPicker> {
  CheckBoxPickerController get checkBoxController => widget.checkBoxController;

  @override
  void initState() {
    super.initState();
    checkBoxController.search('');
    checkBoxController.getData();
  }

  void _showCheckBoxList() {
    if (checkBoxController.enable.value == false) return;
    if (checkBoxController.checkboxItems.isNotEmpty) {
      checkBoxController.initSelectState();

      var titleSearch = Expanded(
        child: CupertinoSearchTextField(
          decoration: BoxDecoration(
            color: Colors.white54,
            borderRadius: BorderRadius.circular(20),
          ),
          placeholder: 'picker_search'.tr,
          onChanged: (String value) => checkBoxController.search(value),
        ),
      );

      var titleButtonConfirm = TextButton(
        onPressed: () {
          var checked = checkBoxController.checkboxItems
              .where((v) => (v as PickerMesMoldingPackArea).isChecked);
          if (checked.isEmpty) {
            showSnackBar(
                title: checkBoxController.getButtonName(),
                message: 'widget_picker_select_at_least_one'.tr);
          } else {
            checkBoxController.select();
            Get.back();
          }
        },
        child: Text(
          'dialog_default_confirm'.tr,
          style: const TextStyle(
            color: Colors.blueAccent,
            fontSize: 20,
          ),
        ),
      );

      var selectAll = Card(
        child: Obx(() => Checkbox(
              value: checkBoxController.isSelectAll.value,
              onChanged: (checked) =>
                  checkBoxController.refreshCheckedList(checked!),
            )),
      );

      showPopup(
          Column(
            children: [
              Container(
                height: 80,
                color: Colors.grey[200],
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _titleButtonCancel,
                    titleSearch,
                    titleButtonConfirm,
                    selectAll,
                  ],
                ),
              ),
              Expanded(
                child: Obx(() => ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: checkBoxController.checkboxItems.length,
                      itemBuilder: (BuildContext context, int index) => Card(
                        child: CheckboxListTile(
                          title: Text(
                            checkBoxController.checkboxItems[index].toShow(),
                          ),
                          value: (checkBoxController.checkboxItems[index]
                                  as PickerMesMoldingPackArea)
                              .isChecked,
                          onChanged: (checked) => checkBoxController
                              .refreshCheckedItem(index, checked!),
                        ),
                      ),
                    )),
              )
            ],
          ),
          height: 300);
    } else {
      checkBoxController.getData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      margin: EdgeInsets.all(widget.margin),
      padding: EdgeInsets.only(
        left: 10,
        top: widget.margin > 0 ? widget.margin - 2 : 0,
        bottom: widget.margin > 0 ? widget.margin - 2 : 0,
        right: widget.margin > 0 ? widget.margin - 2 : 0,
      ),
      decoration: BoxDecoration(
        color: widget.bkgColor,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Obx(() => Expanded(
                child: SizedBox(
                  height: 40,
                  child: Marquee(
                    text: checkBoxController.loadingError.isEmpty
                        ? checkBoxController.selectedText.value
                        : checkBoxController.loadingError.value,
                    scrollAxis: Axis.horizontal,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    blankSpace: 20.0,
                    // pauseAfterRound: const Duration(seconds: 1),
                  ),
                ),
              )),
          const SizedBox(width: 10),
          Obx(() => SizedBox(
                height: 35,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.only(left: 10, right: 10),
                    backgroundColor: checkBoxController.checkboxItems.isEmpty
                        ? Colors.red
                        : checkBoxController.enable.value
                            ? Colors.blue
                            : Colors.grey,
                    foregroundColor: checkBoxController.checkboxItems.isEmpty
                        ? Colors.orange
                        : Colors.greenAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  onPressed: () => _showCheckBoxList(),
                  child: Text(
                    checkBoxController.checkboxItems.isNotEmpty
                        ? checkBoxController.buttonName ??
                            checkBoxController.getButtonName()
                        : 'picker_refresh'.tr,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ))
        ],
      ),
    );
  }
}
