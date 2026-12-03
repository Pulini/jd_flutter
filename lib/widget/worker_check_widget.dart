import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/worker_info.dart';
import 'package:jd_flutter/utils/utils.dart';

/// 工号输入校验框：输入工号后自动查询员工信息并回显姓名
///
/// 使用说明：
/// - 输入长度 ≥ 6 位才触发查询，查询成功后在输入框下方（helperText）显示员工姓名；
/// - 查询失败时在 errorText 位置显示错误信息；
/// - 校验结果始终通过 [onChanged] 抛给调用方：成功为 `WorkerInfo`，失败/清空为 `null`；
/// - [init] 非空时会在初始化阶段自动查询一次。
///
/// 示例：
/// ```dart
/// WorkerCheck(
///   hint: '请输入工号',
///   onChanged: (worker) => selectedWorker = worker,
/// )
/// ```
class WorkerCheck extends StatefulWidget {
  /// 创建工号校验框
  const WorkerCheck({
    super.key,
    required this.onChanged,
    this.hint,
    this.init,
    this.hintColor,
    this.workerNameColor,
  });

  /// 校验结果回调：查询成功返回员工信息，失败或清空返回 null
  final Function(WorkerInfo?) onChanged;

  /// 输入框 label 提示文字，为空时使用多语言文案“请输入工号”
  final String? hint;

  /// label 文字颜色，默认 `Colors.black54`
  final Color? hintColor;

  /// 初始工号，非空时自动查询
  final String? init;

  /// 员工姓名回显颜色，默认 `Colors.green.shade700`
  final Color? workerNameColor;

  @override
  State<WorkerCheck> createState() => _WorkerCheckState();
}

class _WorkerCheckState extends State<WorkerCheck> {
  var controller = TextEditingController();
  var name = ''.obs;
  var error = ''.obs;

  @override
  void initState() {
    if (widget.init?.isNotEmpty == true) {
      controller.text = widget.init!;
      checkWorker(widget.init!);
    }
    super.initState();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void checkWorker(String number) {
    if (number.length >= 6) {
      getWorkerInfo(
          number: number,
          workers: (worker) {
            name.value = worker[0].empName ?? '';
            error.value = '';
            widget.onChanged.call(worker[0]);
            hidKeyboard();
          },
          error: (s) {
            name.value = '';
            error.value = s;
            widget.onChanged.call(null);
          });
    } else {
      name.value = '';
      error.value = '';
      widget.onChanged.call(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      margin: const EdgeInsets.all(5),
      child: Obx(() => TextField(
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            controller: controller,
            onChanged: (s) => checkWorker(s),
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
                borderRadius: BorderRadius.circular(30),
                borderSide: const BorderSide(
                  color: Colors.transparent,
                ),
              ),
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(30)),
              ),
              helperText: name.value,
              helperStyle: TextStyle(color: widget.workerNameColor ?? Colors.green.shade700),
              errorText: error.value.isNotEmpty ? error.value : null,
              labelText: widget.hint != null && widget.hint!.isNotEmpty
                  ? widget.hint
                  : 'widget_input_employee_number'.tr,
              labelStyle: TextStyle(color:widget.hintColor?? Colors.black54),
              suffixIcon: IconButton(
                icon: const Icon(Icons.close, color: Colors.grey),
                onPressed: () {
                  controller.clear();
                  name.value = '';
                  error.value = '';
                  widget.onChanged.call(null);
                },
              ),
            ),
          )),
    );
  }
}
