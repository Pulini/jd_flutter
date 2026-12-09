import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/production_dispatch_order_info.dart';
import 'package:jd_flutter/fun/dispatching/production_dispatch/production_dispatch_dialogs.dart';
import 'package:jd_flutter/fun/dispatching/production_dispatch/production_dispatch_state.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/picker/picker_controller.dart';
import 'package:jd_flutter/widget/picker/picker_view.dart';
import 'package:jd_flutter/widget/switch_button_widget.dart';
import 'package:jd_flutter/widget/web_page.dart';
import 'package:jd_flutter/widget/webview_file_chooser.dart';
import 'package:marquee/marquee.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:url_launcher/url_launcher_string.dart';

import 'production_dispatch_logic.dart';
import 'package:jd_flutter/route.dart';

/// 生产派工页：查询生产派工单并执行派工/打印
///
/// 使用说明：作为独立路由打开；列表分两种布局（普通/手机），底部为批量操作按钮。
class ProductionDispatchPage extends StatefulWidget {
  const ProductionDispatchPage({super.key});

  @override
  State<ProductionDispatchPage> createState() => _ProductionDispatchPageState();
}

class Person {
  String name;
  double height;

  Person(this.name, this.height);
}

class _ProductionDispatchPageState extends State<ProductionDispatchPage> {
  final logic = Get.put(ProductionDispatchLogic());
  final state = Get.find<ProductionDispatchLogic>().state;

  var itemTitleStyle = const TextStyle(color: Colors.white, fontSize: 16);

  //日期选择器的控制器
  var dpcStartDate = DatePickerController(
    PickerType.startDate,
    saveKey: '${RouteConfig.productionDispatch.name}${PickerType.startDate}',
  )..firstDate = DateTime(
      DateTime.now().year - 5, DateTime.now().month, DateTime.now().day);

  //日期选择器的控制器
  var dpcEndDate = DatePickerController(
    PickerType.endDate,
    saveKey: '${RouteConfig.productionDispatch.name}${PickerType.endDate}',
  );
  var tecInstruction = TextEditingController();
  late final WebViewController webViewController;

  List<Widget> _queryWidgets() {
    return [
      EditText(
        hint: 'production_dispatch_instruction_hint'.tr,
        controller: tecInstruction,
      ),
      DatePicker(pickerController: dpcStartDate),
      DatePicker(pickerController: dpcEndDate),
      Obx(() => state.isSelectedMergeOrder.value
          ? Container()
          : SwitchButton(
              onChanged: (bool isSelect) {
                state.isSelectedOutsourcing.value = isSelect;
                spSave('${Get.currentRoute}/isSelectedOutsourcing', isSelect);
              },
              name: 'production_dispatch_query_show_outsourcing'.tr,
              value: state.isSelectedOutsourcing.value,
            )),
      Obx(() => SwitchButton(
            onChanged: (bool isSelect) {
              state.isSelectedClosed.value = isSelect;
              spSave('${Get.currentRoute}/isSelectedClosed', isSelect);
            },
            name: 'production_dispatch_query_show_close'.tr,
            value: state.isSelectedClosed.value,
          )),
      Obx(() => state.isSelectedMergeOrder.value
          ? Container()
          : SwitchButton(
              onChanged: (bool isSelect) {
                if (!isSelect && state.orderList.isNotEmpty) {
                  for (var value in state.orderList) {
                    value.select.value = false;
                  }
                }
                logic.refreshBottomButtons();
                state.isSelectedMany.value = isSelect;
                spSave('${Get.currentRoute}/isSelectedMany', isSelect);
              },
              name: 'production_dispatch_query_many_select'.tr,
              value: state.isSelectedMany.value,
            )),
      Obx(() => SwitchButton(
            onChanged: (bool isSelect) {
              if (isSelect) {
                state.isSelectedOutsourcing.value = false;
                state.isSelectedMany.value = false;
              }
              state.isSelectedMergeOrder.value = isSelect;
              spSave('${Get.currentRoute}/isSelectedMergeOrder', isSelect);
            },
            name: 'production_dispatch_query_merge_orders'.tr,
            value: state.isSelectedMergeOrder.value,
          )),
      Padding(
        padding: const EdgeInsets.all(10),
        child: CombinationButton(
          text: 'production_dispatch_query_progress'.tr,
          backgroundColor: Colors.green,
          click: () => logic.queryProgress(
            startTime: dpcStartDate.getDateFormatYMD(),
            endTime: dpcEndDate.getDateFormatYMD(),
            instruction: tecInstruction.text,
          ),
        ),
      )
    ];
  }

  Widget _item1(List<ProductionDispatchOrderInfo> list, int index) =>
      _ProductionDispatchItem1(
        data: list[index],
        index: index,
        logic: logic,
        itemTitleStyle: itemTitleStyle,
        printStatusText: (s) => _printStatusText(s),
        printTextColor: (s) => _printTextColor(s),
      );



  Color _printTextColor(String? printStatus) {
    return printStatus == null
        ? Colors.red
        : printStatus == '1'
            ? Colors.orange
            : printStatus == '2'
                ? Colors.green
                : printStatus == '3'
                    ? Colors.blue
                    : Colors.red;
  }

  String _printStatusText(String printStatus) => printStatus == '1'
      ? 'production_dispatch_print_type_printed'.tr
      : printStatus == '2'
          ? 'production_dispatch_print_type_unprinted'.tr
          : printStatus == '3'
              ? 'production_dispatch_print_type_partial_printed'.tr
              : 'production_dispatch_print_type_error'.tr;

  Widget _item2(List<ProductionDispatchOrderInfo> list) =>
      _ProductionDispatchItem2(
        list: list,
        logic: logic,
        itemTitleStyle: itemTitleStyle,
        printStatusText: (s) => _printStatusText(s),
        printTextColor: (s) => _printTextColor(s),
      );

  Widget _bottomButtons() =>
      _ProductionDispatchBottomButtons(
        state: state,
        logic: logic,
        onQuery: () => _query(),
        onOpenInstruction: _openInstruction,
      );

  dynamic _query() => logic.query(
      startTime: dpcStartDate.getDateFormatYMD(),
      endTime: dpcEndDate.getDateFormatYMD(),
      instruction: tecInstruction.text);

  @override
  void initState() {
    if (GetPlatform.isAndroid || GetPlatform.isIOS) {
      webViewController = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.transparent)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (String url) {
              loadingShow('picker_loading'.tr);
            },
            onPageFinished: (String url) {
              loadingDismiss();
            },
            onHttpError: (HttpResponseError error) {
              loadingDismiss();
            },
            onWebResourceError: (WebResourceError error) {
              loadingDismiss();
            },
          ),
        );
      // H5 里的 <input type="file"> 需要注册文件选择回调，否则点击无反应
      attachWebViewFileChooser(webViewController);
    }
    super.initState();
  }

  /// 构建WebView（参考 ViewInstructionDetailsPage：直接渲染在当前页面 body 内）
  Widget _webViewWidget() {
    if (GetPlatform.isAndroid) {
      return WebViewWidget.fromPlatformCreationParams(
        params: AndroidWebViewWidgetCreationParams(
          controller: webViewController.platform,
          displayWithHybridComposition: true,
        ),
      );
    }
    return WebViewWidget(controller: webViewController);
  }

  // 指令表：移动端把 html 加载进当前页 WebView 并切换显示；桌面端直接打开浏览器
  void _openInstruction(String html) {
    if (GetPlatform.isAndroid || GetPlatform.isIOS) {
      webViewController.loadHtmlString(html);
      state.showInstructionWeb.value = true;
    } else {
      launchUrlString(html);
    }
  }

  @override
  Widget build(BuildContext context) {
    return pageBodyWithDrawer(
      queryWidgets: _queryWidgets(),
      query: () => _query(),
      body: Obx(
        () {
          final web = state.showInstructionWeb.value;
          return PopScope(
            // 列表模式：允许原生返回（行为和改之前一致，正常退出页面）
            // 网页模式：拦截返回，先关掉网页、回到派工单列表（不退出页面）
            canPop: !web,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop && web) {
                state.showInstructionWeb.value = false;
              }
            },
            child: web
                ? Column(
                    children: [
                      Expanded(child: _webViewWidget()),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(
                        child: state.isSelectedMergeOrder.value
                            ? ListView.builder(
                                padding: const EdgeInsets.all(8),
                                itemCount: state.orderGroupList.length,
                                itemBuilder: (c, i) => _item2(
                                  state.orderGroupList.entries
                                      .elementAt(i++)
                                      .value,
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(8),
                                itemCount: state.orderList.length,
                                itemBuilder: (c, i) => _item1(state.orderList, i),
                              ),
                      ),
                      state.isSelectedMergeOrder.value
                          ? Container()
                          : state.orderList.isEmpty
                              ? Container()
                              : _bottomButtons()
                    ],
                  ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    if (GetPlatform.isAndroid || GetPlatform.isIOS) {
      webViewController.clearLocalStorage();
    }
    Get.delete<ProductionDispatchLogic>();
    super.dispose();
  }
}

Expanded _buildDispatchText(String text, Color backgroundColor) {
  return Expanded(
    child: Container(
      height: 30,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        border: Border.all(
          color: Colors.black,
          width: 1,
        ),
        color: backgroundColor,
      ),
      child: Text(text),
    ),
  );
}

/// 生产派工列表项（普通布局）
///
/// 使用说明：[data] 为派工单数据，[index] 为行号，[logic] 用于操作；
/// [itemTitleStyle] 为标题样式，[printStatusText]/[printTextColor] 负责打印状态文案与配色。
class _ProductionDispatchItem1 extends StatelessWidget {
  final ProductionDispatchOrderInfo data;
  final int index;
  final ProductionDispatchLogic logic;
  final TextStyle itemTitleStyle;
  final String Function(String) printStatusText;
  final Color Function(String?) printTextColor;

  const _ProductionDispatchItem1({
    required this.data,
    required this.index,
    required this.logic,
    required this.itemTitleStyle,
    required this.printStatusText,
    required this.printTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => logic.item1click(index),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: data.select.value ? Colors.green : Colors.blue.shade900,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'production_dispatch_dispatch_order_no'.trArgs([
                      data.sapOrderBill.ifEmpty(data.orderBill ?? ''),
                    ]),
                    style: itemTitleStyle,
                  ),
                ),
                Expanded(
                  child: Text(
                    'production_dispatch_plan_tracking_number'.trArgs([
                      data.planBill ?? '',
                    ]),
                    style: itemTitleStyle,
                  ),
                ),
                if (data.plantBody?.isNotEmpty == true)
                  Expanded(
                    child: Text(
                      'production_dispatch_factory_type_body'.trArgs([
                        data.plantBody ?? '',
                      ]),
                      style: itemTitleStyle,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.only(left: 5, top: 5, right: 5),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'production_dispatch_material'.trArgs([
                      data.materialCode ?? '',
                      data.materialName ?? '',
                    ]),
                    style: TextStyle(
                      color: Colors.blue.shade900,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (data.pastDay == true)
                  Text('production_dispatch_timeout'.tr,
                      style: const TextStyle(color: Colors.red)),
                Text(
                  printStatusText(data.printStatus ?? ''),
                  style: TextStyle(color: printTextColor(data.printStatus)),
                )
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.only(left: 5, top: 5, right: 5),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'production_dispatch_total_order'.trArgs([
                      data.workNumberTotal.toShowString(),
                    ]),
                    style: const TextStyle(color: Colors.green),
                  ),
                ),
                Expanded(
                  child: Text(
                    'production_dispatch_dispatch_date'.trArgs([
                      data.orderDate ?? '',
                    ]),
                  ),
                ),
                Expanded(
                  child: Text(
                    'production_dispatch_plan_start_date'.trArgs([
                      data.planStartTime ?? '',
                    ]),
                  ),
                ),
                Expanded(
                  child: Text('production_dispatch_plan_end_date'.trArgs([
                    data.planEndTime ?? '',
                  ])),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.only(left: 5, top: 5, right: 5),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'production_dispatch_stock_in_qty'.trArgs([
                      data.stockInQty.toShowString(),
                    ]),
                  ),
                ),
                Expanded(
                  child: Text(
                    'production_dispatch_report_qty'.trArgs([
                      data.reportedNumber.toShowString(),
                    ]),
                  ),
                ),
                Expanded(
                  child: Text(
                    'production_dispatch_reported_not_record_working'.trArgs([
                      data.reportedUnscheduled.toShowString(),
                    ]),
                  ),
                ),
                Expanded(
                  child: Text(
                    'production_dispatch_record_working_not_stock_in'.trArgs([
                      data.reportedUnentered.toShowString(),
                    ]),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(5),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(10),
                bottomRight: Radius.circular(10),
              ),
            ),
            child: Row(
              children: [
                Text('production_dispatch_group'.trArgs([
                  data.group ?? '',
                ])),
                if (data.size?.isNotEmpty == true)
                  Expanded(
                    child: SizedBox(
                      height: 20,
                      child: Marquee(
                        text: data.getSizeText(),
                        scrollAxis: Axis.horizontal,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        blankSpace: 20,
                        startPadding: 200,
                        pauseAfterRound: const Duration(seconds: 1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 生产派工列表项（手机布局）
///
/// 使用说明：[list] 为当前派工单下的明细集合，其余参数同 `_ProductionDispatchItem1`。
class _ProductionDispatchItem2 extends StatefulWidget {
  final List<ProductionDispatchOrderInfo> list;
  final ProductionDispatchLogic logic;
  final TextStyle itemTitleStyle;
  final String Function(String) printStatusText;
  final Color Function(String?) printTextColor;

  const _ProductionDispatchItem2({
    required this.list,
    required this.logic,
    required this.itemTitleStyle,
    required this.printStatusText,
    required this.printTextColor,
  });

  @override
  State<_ProductionDispatchItem2> createState() =>
      _ProductionDispatchItem2State();
}

class _ProductionDispatchItem2State extends State<_ProductionDispatchItem2> {

  @override
  Widget build(BuildContext context) {
    var data = widget.list[0];
    var buttonStyle = ButtonStyle(
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
      ),
      side: WidgetStateProperty.all(
        BorderSide(
          color: widget.printTextColor(data.printStatus),
          width: 2,
        ),
      ),
    );

    var sumOfStockInQty = widget.list
        .map((item) => item.stockInQty)
        .reduce((value, current) => value! + current!)
        .toShowString();

    var sumOfWorkNumberTotal = widget.list
        .map((item) => item.workNumberTotal)
        .reduce((value, current) => value! + current!)
        .toShowString();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.blue.shade900,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(10),
              topRight: Radius.circular(10),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'production_dispatch_dispatch_order_no'.trArgs([
                    data.sapOrderBill?.ifEmpty(data.orderBill ?? '') ?? '',
                  ]),
                  style: widget.itemTitleStyle,
                ),
              ),
              if (data.plantBody?.isNotEmpty == true)
                Text(
                  'production_dispatch_type_body'.trArgs([
                    data.plantBody ?? '',
                  ]),
                  style: widget.itemTitleStyle,
                ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.only(left: 5, top: 5, right: 5),
          color: Colors.white,
          height: 40,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'production_dispatch_material'.trArgs([
                    data.materialCode ?? '',
                    data.materialName ?? '',
                  ]),
                  style: TextStyle(
                    color: Colors.blue.shade900,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => widget.logic.materialLabelMaintenance(data),
                style: buttonStyle,
                child: Text(
                  widget.printStatusText(data.printStatus ?? ''),
                  style: TextStyle(color: widget.printTextColor(data.printStatus)),
                ),
              )
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.only(left: 5, top: 5, right: 5),
          color: Colors.white,
          child: Row(
            children: [
              _buildDispatchText(
                  'production_dispatch_plan_tracking_number_tips'.tr,
                  Colors.blue.shade100),
              _buildDispatchText(
                  'production_dispatch_dispatch_date_tips'.tr,
                  Colors.blue.shade100),
              _buildDispatchText(
                  'production_dispatch_plan_start_date_tips'.tr,
                  Colors.blue.shade100),
              _buildDispatchText(
                  'production_dispatch_plan_end_date_tips'.tr,
                  Colors.blue.shade100),
              _buildDispatchText(
                  'production_dispatch_completed_tips'.tr,
                  Colors.blue.shade100),
            ],
          ),
        ),
        for (var i = 0; i < widget.list.length; ++i)
          Container(
            padding: const EdgeInsets.only(left: 5, right: 5),
            color: Colors.white,
            child: Row(
              children: [
                _buildDispatchText(widget.list[i].planBill ?? '', Colors.white),
                _buildDispatchText(widget.list[i].orderDate ?? '', Colors.white),
                _buildDispatchText(widget.list[i].planStartTime ?? '', Colors.white),
                _buildDispatchText(widget.list[i].planEndTime ?? '', Colors.white),
                _buildDispatchText(widget.list[i].getProgress(), Colors.white),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.all(5),
          margin: const EdgeInsets.only(bottom: 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(10),
              bottomRight: Radius.circular(10),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  'production_dispatch_group'.trArgs([
                    data.group ?? '',
                  ]),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 1,
                child: Text('$sumOfStockInQty/$sumOfWorkNumberTotal'),
              )
            ],
          ),
        ),
      ],
    );
  }
}

/// 生产派工底部操作按钮组
///
/// 使用说明：[state]/[logic] 用于批量操作；[onQuery] 为查询回调；[onOpenInstruction] 为打开作业指导书回调。
class _ProductionDispatchBottomButtons extends StatelessWidget {
  final ProductionDispatchState state;
  final ProductionDispatchLogic logic;
  final VoidCallback onQuery;
  final Function(String)? onOpenInstruction;

  const _ProductionDispatchBottomButtons({
    required this.state,
    required this.logic,
    required this.onQuery,
    this.onOpenInstruction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.white, Colors.green.shade100],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      height: 40,
      child: Obx(
        () => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  state.isSelectedMany.value
                      ? Container()
                      : CombinationButton(
                          combination: Combination.left,
                          isEnabled: state.cbIsEnabledMaterialList.value,
                          text: 'production_dispatch_bt_material_list'.tr,
                          click: () => logic.orderMaterialList(),
                        ),
                  state.isSelectedMany.value
                      ? Container()
                      : CombinationButton(
                          combination: Combination.middle,
                          isEnabled: state.cbIsEnabledInstruction.value,
                          text: 'production_dispatch_bt_instruction'.tr,
                          click: () => logic.queryFile(
                            toWeb: (html) => onOpenInstruction?.call(html),
                          ),
                        ),
                  state.isSelectedMany.value
                      ? Container()
                      : CombinationButton(
                          combination: Combination.middle,
                          isEnabled:
                              state.cbIsEnabledProcessInstruction.value,
                          text: 'production_dispatch_bt_process_instruction'
                              .tr,
                          click: () => logic.processSpecification(
                              manufactureInstructionsDialog),
                        ),
                  state.isSelectedMany.value
                      ? Container()
                      : CombinationButton(
                          combination: Combination.middle,
                          isEnabled: state.cbIsEnabledColorMatching.value,
                          text: 'production_dispatch_bt_color_matching'.tr,
                          click: () => logic.colorMatching(
                            (list, id) => colorListDialog(
                              list,
                              (s) => logic.getColorPdf(
                                s,
                                id,
                                (url) => Get.to(() => WebPage(url: url)),
                              ),
                            ),
                          ),
                        ),
                  state.isSelectedMany.value
                      ? Container()
                      : CombinationButton(
                          combination: Combination.middle,
                          isEnabled: state.cbIsEnabledProcessOpen.value,
                          text: state.cbNameProcess.value,
                          click: () =>
                              logic.offOnProcess(refresh: () => onQuery()),
                        ),
                  state.isSelectedMany.value
                      ? Container()
                      : CombinationButton(
                          combination: Combination.middle,
                          isEnabled: state.cbIsEnabledDeleteDownstream.value,
                          text:
                              'production_dispatch_bt_delete_downstream'.tr,
                          click: () => logic.deleteDownstream(
                              refresh: () => onQuery()),
                        ),
                  state.isSelectedMany.value
                      ? Container()
                      : CombinationButton(
                          combination: Combination.middle,
                          isEnabled:
                              state.cbIsEnabledDeleteLastReport.value,
                          text:
                              'production_dispatch_bt_delete_last_report'.tr,
                          click: () => logic.deleteLastReport(
                              refresh: () => onQuery()),
                        ),
                  state.isSelectedMany.value
                      ? Container()
                      : CombinationButton(
                          combination: Combination.middle,
                          isEnabled:
                              state.cbIsEnabledLabelMaintenance.value,
                          text:
                              'production_dispatch_bt_label_maintenance'.tr,
                          click: () => logic.labelMaintenance(),
                        ),
                  state.isSelectedMany.value
                      ? Container()
                      : CombinationButton(
                          combination: Combination.middle,
                          isEnabled: state.cbIsEnabledUpdateSap.value,
                          text: 'production_dispatch_bt_update_sap'.tr,
                          click: () =>
                              logic.updateSap(refresh: () => onQuery()),
                        ),
                  state.isSelectedMany.value
                      ? Container()
                      : CombinationButton(
                          combination: Combination.middle,
                          isEnabled:
                              state.cbIsEnabledPrintMaterialHead.value,
                          text:
                              'production_dispatch_bt_print_material_head'
                                  .tr,
                          click: () => logic.getSurplusMaterial(
                            print: (list) => showSelectMaterialPopup(
                              surplusMaterialList: list,
                              print: (data) =>
                                  logic.printSurplusMaterial(data),
                            ),
                          ),
                        ),
                  state.isSelectedMany.value
                      ? Container()
                      : CombinationButton(
                          combination: Combination.right,
                          isEnabled: state.cbIsEnabledReportSap.value,
                          text: 'production_dispatch_bt_report_sap'.tr,
                          click: () => sapReportDialog(
                            initQty: logic.getReportMax(),
                            callback: (qty) => logic.reportToSap(
                              qty: qty,
                              refresh: () => () => onQuery(),
                            ),
                          ),
                        ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            CombinationButton(
              isEnabled: state.cbIsEnabledPush.value,
              text: 'production_dispatch_bt_push'.tr,
              click: () => logic.push(),
            ),
            const SizedBox(width: 10),
          ],
        ),
      ),
    );
  }
}
