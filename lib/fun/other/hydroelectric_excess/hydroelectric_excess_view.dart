import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/device_list_info.dart';
import 'package:jd_flutter/fun/other/hydroelectric_excess/hydroelectric_excess_logic.dart';
import 'package:jd_flutter/fun/other/hydroelectric_excess/hydroelectric_excess_treat_list_view.dart';
import 'package:jd_flutter/widget/combination_button_widget.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/edit_text_widget.dart';
import 'package:jd_flutter/widget/scanner.dart';

/// 水电超耗页：录入并上报水电超耗数据
///
/// 使用说明：作为独立路由打开；可进入超耗处理列表页。
class HydroelectricExcessPage extends StatefulWidget {
  const HydroelectricExcessPage({super.key});

  @override
  State<HydroelectricExcessPage> createState() =>
      _HydroelectricExcessPageState();
}

class _HydroelectricExcessPageState extends State<HydroelectricExcessPage> {
  final logic = Get.put(HydroelectricExcessLogic());
  final state = Get.find<HydroelectricExcessLogic>().state;

  var hintStyle = const TextStyle(color: Colors.black);
  var textStyle = TextStyle(color: Colors.blue.shade900);
  var textThisTime = TextEditingController(); //本次抄度
  var textNumber = TextEditingController(); //房间号

  SizedBox roomNumberSearchWidget() => SizedBox(
        height: 40,
        child: TextField(
          controller: textNumber,
          style: const TextStyle(color: Colors.black),
          decoration: InputDecoration(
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
            hintText: 'hydroelectric_excess_room_number'.tr,
            hintStyle: const TextStyle(color: Colors.grey),
            suffixIcon: IconButton(
              icon: const Icon(Icons.search, color: Colors.grey),
              onPressed: () {
                if (textNumber.text.isNotEmpty) {
                  logic.searchRoom(
                    searchType: '0',
                    data: DeviceListInfo(
                      number: textNumber.text,
                    ),
                    isBack: false,
                    refresh: (number, nowDegree) {
                      textNumber.text = number;
                      textThisTime.text = nowDegree;
                    },
                  );
                }
              },
            ),
          ),
        ),
      );

  Row _text(String title, String text1) {
    return Row(
      children: [
        Container(
          width: 90,
          height: 40,
          margin: const EdgeInsets.only(right: 10),
          alignment: Alignment.bottomRight,
          child: Text(title, style: hintStyle),
        ),
        Expanded(
          child: Container(
            width: 90,
            height: 40,
            margin: const EdgeInsets.only(right: 20),
            alignment: Alignment.bottomRight,
            child: Text(text1, style: textStyle),
          ),
        ),
      ],
    );
  }

  @override
  void initState() {
    pdaScanner(
      scan: (code) {
        textThisTime.text = code;
        if (code.isNotEmpty) {
          logic.searchRoom(
            searchType: '0',
            data: DeviceListInfo(number: code),
            isBack: false,
            refresh: (number, nowDegree) {
              textNumber.text = number;
              textThisTime.text = nowDegree;
            },
          );
        }
      },
    );
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 10),
          child: InkWell(
            child: const Icon(
              Icons.dehaze,
              size: 35,
              color: Colors.white,
            ),
            onTap: () => state.isShow.toggle(),
          ),
        )
      ],
      body: Obx(
        () => Padding(
          padding: const EdgeInsets.only(left: 10, right: 10),
          child: Column(
            children: [
              Expanded(
                  child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(flex: 3, child: roomNumberSearchWidget()),
                      Expanded(
                          flex: 2,
                          child: EditText(
                            hint: 'hydroelectric_this_copying_process'.tr,
                            onChanged: (v) => logic.countMonth(v),
                            controller: textThisTime,
                          ))
                    ],
                  ),
                  _text('hydroelectric_device_name'.tr,
                      state.dataDetail.value.name.toString()),
                  _text('hydroelectric_type'.tr,
                      state.dataDetail.value.typeName.toString()),
                  _text('hydroelectric_organization_name'.tr,
                      state.dataDetail.value.organizeName.toString()),
                  _text('hydroelectric_building_number'.tr,
                      state.dataDetail.value.dormitoriesName.toString()),
                  _text('hydroelectric_room_number'.tr,
                      state.dataDetail.value.roomNumber.toString()),
                  _text('hydroelectric_last_copying_time'.tr,
                      state.dataDetail.value.lastDateTime.toString()),
                  _text('hydroelectric_last_copying'.tr,
                      state.dataDetail.value.lastDegree.toString()),
                  _text('hydroelectric_usage_this_month'.tr,
                      state.thisMonthUse.value),
                ],
              )),
              Column(
                children: [
                  Obx(() => Visibility(
                        visible: state.isShow.value,
                        child: Row(
                          children: [
                            Expanded(
                                child: SizedBox(
                              width: double.infinity,
                              child: CombinationButton(
                                combination: Combination.left,
                                text: 'hydroelectric_scan_device_code'.tr,
                                click: () =>
                                    Get.to(() => const Scanner())?.then((v) {
                                  if (v != null) {
                                    logic.searchRoom(
                                      searchType: '0',
                                      data:
                                          DeviceListInfo(number: v.toString()),
                                      isBack: false,
                                      refresh: (number, nowDegree) {
                                        textNumber.text = number;
                                        textThisTime.text = nowDegree;
                                      },
                                    );
                                  }
                                }),
                              ),
                            )),
                            Expanded(
                                child: SizedBox(
                              width: double.infinity,
                              child: CombinationButton(
                                combination: Combination.right,
                                text: 'hydroelectric_checked_list'.tr,
                                click: () {
                                  state.isShow.value = false;
                                  Get.to(() =>
                                          const HydroelectricExcessTreatListPage())
                                      ?.then((v) {
                                    if (v == true) {
                                      textNumber.text =
                                          state.dataDetail.value.roomNumber!;
                                      textThisTime.text =
                                          state.dataDetail.value.nowDegree!;
                                    }
                                  });
                                },
                              ),
                            ))
                          ],
                        ),
                      )),
                  Row(
                    children: [
                      Expanded(
                        child: CombinationButton(
                          text: 'other_hydroelectric_recognize_dial'.tr,
                          combination: Combination.left,
                          click: () => logic.arkSendImage(
                            (d) {
                              showSnackBar(message: 'other_hydroelectric_recognize_success'.tr);
                              textThisTime.text = d;
                            },
                          ),
                        ),
                      ),
                      Expanded(
                          child: Obx(
                        () => CombinationButton(
                          combination: Combination.right,
                          text: state.stateToSearch.value == '0'
                              ? 'hydroelectric_submit'.tr
                              : 'hydroelectric_change'.tr,
                          click: () =>
                              state.submit(textThisTime: textThisTime.text),
                        ),
                      )),
                    ],
                  )
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    Get.delete<HydroelectricExcessLogic>();
    super.dispose();
  }
}
