import 'dart:convert';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/people_message_info.dart';
import 'package:jd_flutter/bean/http/response/sap_quality_inspection_type_info.dart';
import 'package:jd_flutter/bean/http/response/show_color_batch.dart';
import 'package:jd_flutter/bean/http/response/stuff_quality_inspection_info.dart';
import 'package:jd_flutter/bean/http/response/stuff_quality_inspection_label_info.dart';
import 'package:jd_flutter/bean/http/response/temporary_order_info.dart';
import 'package:jd_flutter/bean/http/response/visit_photo_bean.dart';
import 'package:jd_flutter/fun/warehouse/in/stuff_quality_inspection/stuff_quality_inspection_label_view.dart';
import 'package:jd_flutter/fun/warehouse/in/stuff_quality_inspection/stuff_quality_inspection_state.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/spinner_widget.dart';

class StuffQualityInspectionLogic extends GetxController {
  final StuffQualityInspectionState state = StuffQualityInspectionState();

  var defectRepairCountController = TextEditingController(); //瑕疵折补数
  var inspectionQuantityController = TextEditingController(); //检验数量控制器
  var waitInspectionQuantityController = TextEditingController(); //待抽检数控制器
  var qualifiedController = TextEditingController(); //合格数控制器
  var unqualifiedQualifiedController = TextEditingController(); //不合数控制器
  var shortQualifiedController = TextEditingController(); //短码数控制器
  var reviewerController = TextEditingController(); //审核人控制器
  var exceptionDescriptionController = TextEditingController(); //异常说明
  var processingMethodController = TextEditingController(); //处理方法
  var ngController = TextEditingController(); //ng类型
  var availabilityController = TextEditingController(); //可利用率

  SpinnerController? spinnerController4;

  //添加照片
  void addPicture(String bitmapBase64) {
    state.picture.add(VisitPhotoBean(photo: bitmapBase64, typeAdd: "1"));
  }

  //删除照片
  void removePicture(int position) {
    state.picture.removeAt(position);
  }

  //分色
  void addColor(String batch, String qty) {
    if (batch.isNotEmpty && qty.isNotEmpty) {
      if (state.inspectionColorList.any((data) => data.batch == batch)) {
        showSnackBar(
            message: 'stuff_quality_inspection_cannot_add_same_color'.tr);
      } else {
        if (state.unColorQty.toString().toDoubleTry() - qty.toDoubleTry() >=
                0 &&
            qty.toDoubleTry() > 0) {
          state.inspectionColorList.add(ShowColorBatch(
            batch: batch,
            qty: qty.toDoubleTry().toShowString(),
          ));
          state.unColorQty.value =
              (state.unColorQty.toString().toDoubleTry() - qty.toDoubleTry())
                  .toFixed(3)
                  .toShowString();
        }
      }
    }
  }

  //移除分色
  void removeColor(int position) {
    state.unColorQty.value = (state.unColorQty.toString().toDoubleTry() +
            state.inspectionColorList[position].qty.toDoubleTry())
        .toFixed(3)
        .toShowString();
    state.inspectionColorList.removeAt(position);
  }

  //全部合格或者全部不合格
  void allBtn() {
    if (state.showAllBtnName.value == '全部合格') {
      //数量全部合格 无受理单位
      unqualifiedQualifiedController.text = '0';
      qualifiedController.text = inspectionQuantityController.text;
      shortQualifiedController.text = '0';
      state.groupTypeEnable.value = false;
      state.abnormalExplanationEnable.value = false;
      state.processingMethodEnable.value = false;

      state.showAllBtnName.value = '全部不合格';
    } else {
      //数量全部不合格
      unqualifiedQualifiedController.text = inspectionQuantityController.text;
      qualifiedController.text = '0';
      shortQualifiedController.text = '0';
      state.groupTypeEnable.value = true;
      state.abnormalExplanationEnable.value = true;
      state.processingMethodEnable.value = true;

      state.showAllBtnName.value = '全部合格';
    }
  }

  //输入了不合格数量
  void inputUnqualified(double qty) {
    if (unqualifiedQualifiedController.text.toDoubleTry() <= 0 &&
        shortQualifiedController.text.toDoubleTry() <= 0) {
      //如果没有不合格数量或短码，没有受理单位

      state.groupTypeEnable.value = false;
      state.groupType.value = '无';
    } else {
      state.groupTypeEnable.value = true;

      if ((qty + shortQualifiedController.text.toDoubleTry()) >
          inspectionQuantityController.text.toDoubleTry()) {
        //如果不合格数量加短码超过了上限，不合格数量等于检验数量-短码

        unqualifiedQualifiedController.text =
            (inspectionQuantityController.text.toDoubleTry() -
                    shortQualifiedController.text.toDoubleTry())
                .toFixed(3)
                .toShowString();
      }
    }

    qualifiedController.text =
        (inspectionQuantityController.text.toDoubleTry() -
                unqualifiedQualifiedController.text.toDoubleTry() -
                shortQualifiedController.text.toDoubleTry())
            .toFixed(3)
            .toShowString();
    state.unqualifiedQuantity.value = qty;
    if (qty == 0) {
      ngController.text = '';
    }
  }

  //输入短码
  void inputShort(double qty) {
    if (unqualifiedQualifiedController.text.toDoubleTry() <= 0 &&
        shortQualifiedController.text.toDoubleTry() <= 0) {
      //如果没有不合格数量或短码，没有受理单位
      state.groupTypeEnable.value = false;
      state.groupType.value = '无';
    } else {
      state.groupTypeEnable.value = true;

      if ((qty + unqualifiedQualifiedController.text.toDoubleTry()) >
          inspectionQuantityController.text.toDoubleTry()) {
        //如果不合格数量加短码超过了上限，不合格数量等于检验数量-不合格

        shortQualifiedController.text =
            (inspectionQuantityController.text.toDoubleTry() -
                    unqualifiedQualifiedController.text.toDoubleTry())
                .toFixed(3)
                .toShowString();
      }
    }

    qualifiedController.text =
        (inspectionQuantityController.text.toDoubleTry() -
                unqualifiedQualifiedController.text.toDoubleTry() -
                shortQualifiedController.text.toDoubleTry())
            .toFixed(3)
            .toShowString();
    state.shortQualifiedQty.value = qty;
    if (qty == 0) {
      ngController.text = '';
    }
  }

  bool hasDefect() {
    var unqualifiedQty = unqualifiedQualifiedController.text.toDoubleTry();
    var shortQty = shortQualifiedController.text.toDoubleTry();
    return unqualifiedQty > 0 || shortQty > 0;
  }

  //确定提交品检
  void submitInspection(
    String inspectionType,
    String type,
    String groupType, {
    List<InstructionInfo>? instructionList,
    required Function(String)? success,
  }) {
    //有异常信息走OA
    if (inspectionQuantityController.text.toDoubleTry() > 0 &&
            unqualifiedQualifiedController.text.toDoubleTry() > 0 ||
        shortQualifiedController.text.toDoubleTry() > 0) {
      if (state.isSizeCode == false &&
          (inspectionQuantityController.text.toDoubleTry() !=
                  unqualifiedQualifiedController.text.toDoubleTry() &&
              inspectionQuantityController.text.toDoubleTry() !=
                  shortQualifiedController.text.toDoubleTry())) {
        // 不同物料并且不是全部不合格或全部短码
        errorDialog(
            content: 'stuff_quality_inspection_not_allow_diff_material'.tr);
      } else {
        getLabelsForOrder(
            inspectionType: inspectionType,
            type: type,
            groupType: groupType,
            instructionList: instructionList,
            success: (mes) {
              success!.call(mes);
            });
      }
    } else {
      if (state.fromInspectionType == '1') {
        createInspectionFromList(false, inspectionType, type, success: (s) {
          success!.call(s);
        });
      } else {
        createInspectionFromDetail(false, inspectionType, type, success: (s) {
          success!.call(s);
        });
      }
    }
  }

  //提交品检时根据送货单及物料获取标签，用于不合格拆标
  void getLabelsForOrder({
    required String inspectionType,
    required String type,
    required String groupType,
    List<InstructionInfo>? instructionList,
    required Function(String)? success,
  }) {
    var upInspectionType = '';
    var upType = '';
    var upGroupType = '';
    var upSubmitGroupType = '';

    if (state.inspectionTypeEnable.value) {
      upInspectionType = inspectionType;
    } else {
      upInspectionType = state.inspectionType.value;
    }

    if (state.typeEnable.value) {
      upType = type;
    } else {
      upType = state.type.value;
    }

    if (state.groupTypeEnable.value) {
      upGroupType = groupType;
    } else {
      upGroupType = state.groupType.value;
    }

    switch (upGroupType) {
      case '无':
        upSubmitGroupType = '';
        break;
      case '面部采购课':
        upSubmitGroupType = '3078';
        break;
      case '底部采购课':
        upSubmitGroupType = '3079';
        break;
      case '采购中心':
        upSubmitGroupType = '3075';
        break;
    }

    if (upInspectionType == '无') {
      showSnackBar(
          message: 'stuff_quality_inspection_please_select_sampling_method'.tr);
      return;
    }
    if (upType == '无') {
      showSnackBar(
          message: 'stuff_quality_inspection_please_select_category'.tr);
      return;
    }
    if (waitInspectionQuantityController.text.toDoubleTry() <= 0) {
      showSnackBar(
          message: 'stuff_quality_inspection_sampling_qty_not_zero'.tr);
      return;
    }
    if (unqualifiedQualifiedController.text.toDoubleTry() > 0 ||
        shortQualifiedController.text.toDoubleTry() > 0) {
      if (upSubmitGroupType.isEmpty) {
        showSnackBar(
            message:
                'stuff_quality_inspection_has_unqualified_please_select_unit'
                    .tr);
        return;
      }
    }
    if (waitInspectionQuantityController.text.toDoubleTry() == 0 ||
        waitInspectionQuantityController.text.toDoubleTry() >
            inspectionQuantityController.text.toDoubleTry()) {
      if (upSubmitGroupType.isEmpty) {
        showSnackBar(
            message:
                'stuff_quality_inspection_sampling_qty_greater_than_zero'.tr);
        return;
      }
    }

    if (unqualifiedQualifiedController.text.toDoubleTry() > 0 &&
        (exceptionDescriptionController.text.isEmpty ||
            processingMethodController.text.isEmpty ||
            ngController.text.isEmpty)) {
      showSnackBar(message: 'stuff_quality_inspection_input_ng_exception'.tr);
      return;
    }
    if (shortQualifiedController.text.toDoubleTry() > 0 &&
        (exceptionDescriptionController.text.isEmpty ||
            processingMethodController.text.isEmpty ||
            ngController.text.isEmpty)) {
      showSnackBar(message: 'stuff_quality_inspection_input_ng_exception'.tr);
      return;
    }
    if ((unqualifiedQualifiedController.text.toDoubleTry() > 0 ||
            shortQualifiedController.text.toDoubleTry() > 0) &&
        reviewerController.text.isEmpty) {
      showSnackBar(
          message:
              'stuff_quality_inspection_has_unqualified_auditor_required'.tr);
      return;
    }

    var body = {};
    if (state.fromInspectionType == '1') {
      var name = <String>[];
      for (var data in state.inspectionsListData) {
        if (!name.contains(data.inspectionOrderNo)) {
          name.add(data.inspectionOrderNo!);
        }
      }
      body = {
        'GT_REQITEMS': [
          for (var i = 0; i < name.length; ++i)
            {
              'MATNR': state.inspectionsListData[0].materialCode,
              'ZDELINO': name[i],
              'VBELNS': [
                for (InstructionInfo item in instructionList ?? [])
                  {
                    'VBELN': item.instruction,
                    'ZTEMPREQTY': item.qty,
                  }
              ]
            }
        ],
      };
    } else {
      state.deliveryNoteNumberToSelect = state.detailInfo!.deliveryNumber!;
      state.inspectionNumberToSelect = state.detailInfo!.temporaryNumber!;
      body = {
        'GT_REQITEMS': [
          for (var i = 0;
              i <
                  state.detailInfo!.receipt!
                      .where((data) => data.isSelected.value == true)
                      .toList()
                      .length;
              ++i)
            {
              'MATNR': state.detailInfo!.receipt!
                  .where((data) => data.isSelected.value == true)
                  .toList()[i]
                  .materialCode,
              'ZDELINO': state.detailInfo!.deliveryNumber,
              'VBELNS': [
                for (InstructionInfo item in instructionList ?? [])
                  {
                    'VBELN': item.instruction,
                    'ZTEMPREQTY': item.qty,
                  }
              ]
            }
        ],
      };
    }
    sapPost(
      loading: 'quality_inspection_get_label'.tr,
      method: webApiSapGetLabelForUnqualified,
      body: body,
    ).then((response) {
      if (response.resultCode == resultSuccess) {
        var list = [
          for (var json in response.data)
            StuffQualityInspectionLabelInfo.fromJson(json)
        ];
        list.add(StuffQualityInspectionLabelInfo(
          barCode: '合计',
          volume: list.map((v) => v.volume ?? 0.0).reduce((a, b) => a.add(b)),
          grossWeight:
              list.map((v) => v.grossWeight ?? 0.0).reduce((a, b) => a.add(b)),
          netWeight:
              list.map((v) => v.netWeight ?? 0.0).reduce((a, b) => a.add(b)),
        ));
        state.labelData.value = list;
        if (state.labelData.isNotEmpty) {
          if (upInspectionType == '抽检') {
            state.labelShortQty = ((shortQualifiedController.text
                            .toDoubleTry() /
                        waitInspectionQuantityController.text.toDoubleTry()) *
                    inspectionQuantityController.text.toDoubleTry())
                .toFixed(3);

            state.labelUnQty = ((unqualifiedQualifiedController.text
                            .toDoubleTry() /
                        waitInspectionQuantityController.text.toDoubleTry()) *
                    inspectionQuantityController.text.toDoubleTry())
                .toFixed(3);
          } else {
            state.labelShortQty =
                shortQualifiedController.text.toDoubleTry().toFixed(3);
            state.labelUnQty =
                unqualifiedQualifiedController.text.toDoubleTry().toFixed(3);
          }

          Get.to(() => const StuffQualityInspectionLabelPage())?.then((v) {
            if (v == true) {
              if (state.fromInspectionType == '1') {
                //品检单列表走异常
                var isLabel = !(state.inspectionsListData
                    .any((data) => data.barCode == ''));
                if (isTestUrl()) {
                  //测试库不走OA
                  createInspectionFromList(isLabel, upInspectionType, upType,
                      success: (s) {
                    success!.call(s);
                  });
                } else {
                  submitInspectionToOAFromList(
                      isLabel, inspectionType, type, groupType, success: (s) {
                    success!.call(s);
                  });
                }
              } else {
                //暂收单详情走异常
                var isLabel = !(state.detailInfo!.receipt!
                    .any((data) => data.barCode == ''));
                if (isTestUrl()) {
                  createInspectionFromDetail(isLabel, upInspectionType, upType,
                      success: (s) {
                    success!.call(s);
                  });
                } else {
                  submitInspectionToOAFromDetail(
                      isLabel, inspectionType, type, groupType, success: (s) {
                    success!.call(s);
                  });
                }
              }
            }
          });
        }
      } else {
        if (state.fromInspectionType == '1') {
          /* 张欣：改为统一先发OA后创建品检单
            createInspectionFromList(false, inspectionType, type, success: (s) {
            success!.call(s);
          });
          */
          if (isTestUrl()) {//测试库不走OA
            createInspectionFromList(false, inspectionType, type, success: (s) {
              success!.call(s);
            });
          } else {
            submitInspectionToOAFromList(false, inspectionType, type, groupType,
                success: (s) {
              success!.call(s);
            });
          }
        } else {
          msgDialog(
              content: response.message,
              back: () {
                /* 张欣：改为统一先发OA后创建品检单
                createInspectionFromDetail(false, inspectionType, type,
                    success: (s) {
                  success!.call(s);
                });
                */
                if(isTestUrl()){//测试库不走OA
                  createInspectionFromDetail(false, upInspectionType, upType,
                      success: (s) {
                        success!.call(s);
                      });
                }else {
                  submitInspectionToOAFromDetail(
                      false, inspectionType, type, groupType, success: (s) {
                    success!.call(s);
                  });
                }
              });
        }
      }
    });
  }

  //有不合格数量或短码走OA
  void submitInspectionToOAFromList(
    bool labelSubmit,
    String inspectionType,
    String type,
    String groupType, {
    required Function(String)? success,
  }) {
    var name = state.inspectionsListData[0].materialDescription?.split(',')[0];
    for (var c in state.inspectionsListData) {
      name = ('${name!},');
      name = name + (c.characteristicValue ?? '');
    }

    var upInspectionType = '';
    var upType = '';
    var upSubmitGroupType = '';

    if (state.inspectionTypeEnable.value) {
      upInspectionType = inspectionType;
    } else {
      upInspectionType = state.inspectionType.value;
    }

    if (state.typeEnable.value) {
      upType = type;
    } else {
      upType = state.type.value;
    }

    httpPost(
      method: webApiAbnormalMaterialQuality,
      loading: 'quality_inspection_submit_abnormal'.tr,
      body: {
        'ApplicantNumber': getUserInfo()!.number,
        //申报人工号
        'StorageDate': getDateYMD(),
        //入库日期
        'DeclarationDate': getDateYMD(),
        //申报日期
        'FactoryModel': state.inspectionsListData[0].factoryType,
        //工厂型体
        'DistributiveModel': state.inspectionsListData[0].distributiveForm,
        //分配型体
        'MaterialName': name,
        //物料名称
        'MaterialCode': state.inspectionsListData[0].materialCode,
        //物料编码
        'ExceptionDescription': exceptionDescriptionController.text,
        //异常说明
        'ExceptionType': upType,
        //异常类别
        'ProcessingMethod': processingMethodController.text,
        //处理方法
        'Reviewer': reviewerController.text,
        //审核人
        'AcceptanceUnit': upSubmitGroupType,
        //受理单位
        'InspectionQuantity': inspectionQuantityController.text,
        //检验数量
        'ShortCodesNumber': shortQualifiedController.text,
        //短码数量
        'InspectionUnit': state.inspectionsListData[0].commonUnits,
        //报检单位
        'Photos': [
          for (var pic in state.picture)
            if (pic.typeAdd != '0') {'Photo': pic.photo}
        ],
        //图片
        'SupplierNumber': state.inspectionsListData[0].supplierNumber
        //供应商编号
      },
    ).then((response) {
      if (response.resultCode == resultSuccess) {
        state.toCreateOrderMes = response.message ?? '';
        createInspectionFromList(labelSubmit, upInspectionType, upType,
            success: (s) {
          success!.call(s);
        });
      } else {
        errorDialog(
            content: response.message ?? 'quality_inspection_submit_failed'.tr);
      }
    });
  }

  //创建品检单  (品检单列表)
  void createInspectionFromList(
    bool labelSubmit,
    String upInspectionType,
    String upType, {
    required Function(String)? success,
  }) {
    var countQuality = 0.0; //合格数量
    var countUnQuality = 0.0; //不合格数量
    var countShortQuality = 0.0; //短码
    var countWaitQuality =
        waitInspectionQuantityController.text.toDoubleTry(); //抽检数量
    var countInspectionQuality =
        inspectionQuantityController.text.toDoubleTry(); //检验数量

    if (upInspectionType == '抽检') {
      countShortQuality = ((shortQualifiedController.text.toDoubleTry() /
                  waitInspectionQuantityController.text.toDoubleTry()) *
              inspectionQuantityController.text.toDoubleTry())
          .toFixed(3);

      countUnQuality = ((unqualifiedQualifiedController.text.toDoubleTry() /
                  waitInspectionQuantityController.text.toDoubleTry()) *
              inspectionQuantityController.text.toDoubleTry())
          .toFixed(3);

      countQuality = (inspectionQuantityController.text.toDoubleTry() -
              countShortQuality -
              countUnQuality)
          .toFixed(3);
    } else {
      countShortQuality = shortQualifiedController.text.toDoubleTry();
      countUnQuality = unqualifiedQualifiedController.text.toDoubleTry();
      countQuality = qualifiedController.text.toDoubleTry();
    }

    for (var data in state.inspectionsListData) {
      //初始化合格数 . 短码 不合格
      data.qualifiedQuantity = '0';
      data.shortCodesNumber = '0';
      data.unqualifiedQuantity = '0';
    }

    if (labelSubmit) {
      //不合格数>0  分配不合格数
      if (countUnQuality > 0) {
        for (var label in state.labelData.where((v) => v.select).toList()) {
          //选中的贴标和
          var qty = label.unqualified!;
          state.inspectionsListData
              .where((v) =>
                  v.barCode == label.barCode &&
                  label.instructions!.any((v2) =>
                      v2.instruction ==
                      v.salesAndDistributionVoucherNumber)) //品检单数据和贴标匹配
              .forEach((subData) {
            if (qty >= subData.inspectionQuantity.toDoubleTry()) {
              subData.unqualifiedQuantity = subData.inspectionQuantity;
              qty = qty.sub(subData.inspectionQuantity.toDoubleTry());
            } else {
              subData.unqualifiedQuantity = qty.toShowString();
              qty = 0.0;
            }
          });
        }
      }

      if (countShortQuality > 0) {
        //短码数量大于0 说明可以分配短码
        for (var label in state.labelData.where((v) => v.select).toList()) {
          var qty = label.short!;
          state.inspectionsListData
              .where((v) =>
                  v.barCode == label.barCode &&
                  label.instructions!.any((v2) =>
                      v2.instruction == v.salesAndDistributionVoucherNumber))
              .forEach((subData) {
            if (qty >=
                subData.inspectionQuantity
                    .toDoubleTry()
                    .sub(subData.unqualifiedQuantity.toDoubleTry())) {
              subData.shortCodesNumber = subData.inspectionQuantity
                  .toDoubleTry()
                  .sub(subData.unqualifiedQuantity.toDoubleTry())
                  .toShowString();
              qty = qty.sub(subData.inspectionQuantity
                  .toDoubleTry()
                  .sub(subData.unqualifiedQuantity.toDoubleTry()));
            } else {
              subData.shortCodesNumber = qty.toShowString();
              qty = 0.0;
            }
          });
        }
      }

      if (countQuality > 0) {
        //合格数>0  分配合格数
        for (var data in state.inspectionsListData) {
          //合格数量大于检验数量
          if (countQuality >=
              data.inspectionQuantity
                  .toDoubleTry()
                  .sub(data.unqualifiedQuantity.toDoubleTry())
                  .sub(data.shortCodesNumber.toDoubleTry())) {
            //合格数量=检验数量
            data.qualifiedQuantity = data.inspectionQuantity
                .toDoubleTry()
                .sub(data.unqualifiedQuantity.toDoubleTry())
                .sub(data.shortCodesNumber.toDoubleTry())
                .toShowString();

            //剩余合格数量=总合格数量-检验数量
            countQuality = countQuality.sub(data.inspectionQuantity
                .toDoubleTry()
                .sub(data.unqualifiedQuantity.toDoubleTry())
                .sub(data.shortCodesNumber.toDoubleTry()));
          } else {
            //合格数量=剩余可分配合格数量
            if (countQuality > 0) {
              data.qualifiedQuantity = countQuality.toFixed(3).toShowString();
              countQuality = 0.0;
            }
          }
        }
      }
    } else {
      if (countQuality > 0) {
        //合格数>0  分配合格数
        for (var data in state.inspectionsListData) {
          //合格数量大于检验数量
          if (countQuality >= data.inspectionQuantity.toDoubleTry()) {
            //合格数量=检验数量
            data.qualifiedQuantity = data.inspectionQuantity;

            //剩余合格数量=总合格数量-检验数量
            countQuality =
                countQuality.sub(data.inspectionQuantity.toDoubleTry());
          } else {
            //合格数量=剩余可分配合格数量
            if (countQuality > 0) {
              data.qualifiedQuantity = countQuality.toFixed(3).toShowString();
              countQuality = 0.0;
            }
          }
        }
      }

      //不合格数>0  分配不合格数
      if (countUnQuality > 0) {
        for (var data in state.inspectionsListData) {
          //可分配数量=送货数量-合格数量
          var lastQty = data.inspectionQuantity
              .toDoubleTry()
              .sub(data.qualifiedQuantity.toDoubleTry())
              .sub(data.shortCodesNumber.toDoubleTry());
          if (lastQty > 0) {
            //可分配数量大于0 说明可以进行不合格数量分配
            if (countUnQuality >= lastQty) {
              //不合格数量大于可分配数量
              //不合格数量=可分配数量
              data.unqualifiedQuantity = lastQty.toFixed(3).toShowString();
              //剩余不合格数量=不合格总数-剩余可分配数量
              countUnQuality = countUnQuality.sub(lastQty);
            } else {
              if (countUnQuality > 0) {
                data.unqualifiedQuantity =
                    countUnQuality.toFixed(3).toShowString();
                countUnQuality = 0.0;
              }
            }
          }
        }
      }

      if (countShortQuality > 0) {
        //短码数量大于0 说明可以分配短码
        for (var data in state.inspectionsListData) {
          //剩余可分配数量=送货数量-合格数量-不合格数量

          var lastQty = data.inspectionQuantity
              .toDoubleTry()
              .sub(data.qualifiedQuantity.toDoubleTry())
              .sub(data.unqualifiedQuantity.toDoubleTry());

          //剩余可分配>0 可以分配短码
          if (lastQty > 0) {
            //短码数量大于剩余可分配数量
            if (countShortQuality >= lastQty) {
              //本行短码数量=剩余可分配数量
              data.shortCodesNumber = lastQty.toFixed(3).toShowString();
              //剩余短码数量=总短码数量-剩余可分配数量
              countShortQuality = countShortQuality.sub(lastQty);
            } else {
              //短码数量=剩余短码数量
              if (countShortQuality > 0) {
                data.shortCodesNumber =
                    countShortQuality.toFixed(3).toShowString();
                countShortQuality = 0;
              }
            }
          } else {
            for (var data in state.inspectionsListData) {
              data.shortCodesNumber = '0';
            }
          }
        }
      }
    }

    //抽检数量大于0
    if (countWaitQuality > 0) {
      for (var data in state.inspectionsListData) {
        //抽检数 大于 带过来的抽检数
        if (countWaitQuality >= data.samplingQuantity.toDoubleTry()) {
          //抽检数量 == 抽检数量
          data.samplingQuantity = data.samplingQuantity;

          //剩余抽检数量=总抽检数量-抽检数量
          countWaitQuality =
              countWaitQuality.sub(data.samplingQuantity.toDoubleTry());
        } else {
          //抽检数量=剩余抽检数量
          data.samplingQuantity = countWaitQuality.toFixed(3).toShowString();
        }
      }
    }

    //检验数量大于0
    if (countInspectionQuality > 0) {
      for (var data in state.inspectionsListData) {
        if (countInspectionQuality >= data.inspectionQuantity.toDoubleTry()) {
          //检验数量 == 检验数量
          data.inspectionQuantity = data.inspectionQuantity;

          //剩余检验数量=总检验数量-检验数量
          countInspectionQuality =
              countInspectionQuality.sub(data.inspectionQuantity.toDoubleTry());
        } else {
          //检验数量=剩余检验数量
          data.inspectionQuantity =
              countInspectionQuality.toFixed(3).toShowString();
        }
      }
    }

    var reason = '';
    reason = exceptionDescriptionController.text;
    if (unqualifiedQualifiedController.text.toDoubleTry() > 0) {
      reason = '$reason,不合格数量：${unqualifiedQualifiedController.text}';
    }
    if (shortQualifiedController.text.toDoubleTry() > 0) {
      reason = '$reason,短码数量：${shortQualifiedController.text}';
    }
    reason = '$reason,${processingMethodController.text}';

    var items = <Map>[];
    var defectRepairCount = defectRepairCountController.text.toDoubleTry();
    for (var item in state.inspectionsListData) {
      var drc = 0.0;
      if (defectRepairCount > item.inspectionQuantity.toDoubleTry()) {
        drc = item.inspectionQuantity.toDoubleTry();
        defectRepairCount = defectRepairCount.sub(drc);
      } else {
        drc = defectRepairCount;
        defectRepairCount = 0.0;
      }
      items.add({
        'BasicQuantity': '',
        'BasicUnit': '',
        'Coefficient': '',
        'CommonUnits': '',
        'DistributiveForm': '',
        'FactoryType': '',
        'InspectionMethod': upInspectionType,
        'InspectionQuantity': item.inspectionQuantity,
        'MaterialCode': '',
        'PlanLineNumber': '',
        'PurchaseDocumentItemNumber': '',
        'PurchaseVoucherNo': '',
        'QualifiedQuantity': item.qualifiedQuantity,
        'Remarks': '',
        'SalesAndDistributionVoucherNumber': '',
        'SamplingQuantity': item.samplingQuantity,
        'SamplingRatio': '0.0',
        'ShortCodesNumber': item.shortCodesNumber,
        'StorageQuantity': '',
        'TemporaryCollectionBankNo': item.temporaryCollectionBankNo,
        'TemporaryReceiptNo': item.temporaryNo, //暂收单号
        'UnqualifiedQuantity': item.unqualifiedQuantity,
        'DeleteReason': '',
        'DeletedBy': '',
        'InspectionLineNumber': item.inspectionLineNumber,
        'InspectionOrderNo': item.inspectionOrderNo,
        'ZdefQty': drc.toShowString(),
      });
    }
    httpPost(
      method: webApiCreateInspection,
      loading: 'quality_inspection_create_inspection'.tr,
      body: {
        'MES_IdS': getUserInfo()!.userID,
        'MES_Heads': [
          {
            'CompanyCode': state.inspectionsListData[0].companyCode,
            'Creator': '',
            'Factory': state.inspectionsListData[0].factoryNumber,
            'IsConcessive': state.compromise.value ? 'X' : '',
            'ModifiedBy': getUserInfo()!.number,
            'Remarks': state.inspectionsListData[0].remarks,
            'SourceOrderType': state.inspectionsListData[0].sourceOrderType,
            'SupplierAccountNumber':
                state.inspectionsListData[0].supplierNumber,
            'DeletedBy': '',
            'InspectionOrderNo': state.inspectionsListData[0].inspectionOrderNo,
          }
        ],
        'MES_Items': items,
        'MES_Items2': [
          for (var _ in state.inspectionsListData)
            {
              'UnqualifiedGroup': upType,
              'UnqualifiedReason': reason,
              'SourceNumber': state.toCreateOrderMes,
              'AvailAbility': availabilityController.text,
              'ExptypeTxt': ngController.text,
              'TreatMethod': processingMethodController.text,
              'UnqualifiedType': '0'
            }
        ],
        'MES_Items3': [
          for (var item in state.inspectionColorList)
            {
              'Batch': item.batch,
              'ColorSeparationQuantity': item.qty,
              'Creator': getUserInfo()!.number,
              'PurchaseVoucherNo': '',
              'PurchaseDocumentItemNumber': '',
              'SalesAndDistributionVoucherNumber': '',
              'FactoryType': '',
              'MaterialCode': '',
              'BasicUnit': '',
              'BasicQuantity': '',
              'Coefficient': '',
              'CommonUnits': '',
            }
        ],
        'MES_Items4': [],
        'MES_Items5': labelSubmit
            ? [
                for (var item
                    in state.labelData.where((v) => v.select).toList())
                  {
                    'TagId': item.barCode,
                    'TagItemNo': item.number,
                    'PieceNo': item.label,
                    'UnqualifiedQuantity': item.unqualified,
                    'Ladevol': item.volume,
                    'Brgew': item.grossWeight,
                    'Ntgew': item.netWeight,
                    'ShortCodesNumber': item.short,
                  }
              ]
            : []
      },
    ).then((response) {
      if (response.resultCode == resultSuccess) {
        success!
            .call(response.message ?? 'quality_inspection_create_success'.tr);
      } else {
        errorDialog(
            content: response.message ?? 'quality_inspection_create_fail'.tr);
      }
    });
  }

  //根据工号获取人员信息
  void searchPeople(String number) {
    if (number.isNotEmpty && number.length == 6) {
      httpGet(
        method: webApiGetEmpAndLiableByEmpCode,
        params: {
          'EmpCode': number,
        },
      ).then((response) {
        if (response.resultCode == resultSuccess) {
          state.peoPleInfo.value = PeopleMessageInfo.fromJson(response.data);
          reviewerController.text = state.peoPleInfo.value.liableEmpCode ?? '';
        } else {
          errorDialog(content: response.message);
        }
      });
    }
  }

  //品检单列表
  void getData(dynamic jsonDat) {
    List<dynamic> jsonData = jsonDecode(jsonDat);

    state.inspectionsListData = jsonData
        .map((item) => StuffQualityInspectionInfo.fromJson(item))
        .toList();
    state.ordersMap = [
      for (var item in state.inspectionsListData)
        {'ztno': item.inspectionOrderNo ?? '', 'ztseq': ''}
    ];
    var qty = 0.0;

    var name = <String>[];
    for (var c in state.inspectionsListData) {
      qty = qty + c.inspectionQuantity.toDoubleTry();
      if (!name.contains(c.materialCode)) {
        name.add(c.materialCode.toString());
      }
    }
    qualifiedController.text = qty.toFixed(3).toShowString(); //合格数量
    inspectionQuantityController.text = qty.toFixed(3).toShowString(); //检验数量
    state.defectRepairQtyMax.value = qty.toFixed(3);
    waitInspectionQuantityController.text =
        qty.toFixed(3).toShowString(); //待检验数量

    state.isSameCode = name.length == 1; //是否同物料
    state.isShowTips.value = name.length > 1; //多种物料的时候提示
    if (state.inspectionsListData[0].colorSeparation == 'X') {
      state.inspectionType.value = '全检';
      state.inspectionTypeEnable.value = false; //检验方式不可点击
      state.inspectionEnable.value = false; //检验数量不可点击
      state.waitInputInspectionEnable.value = false; //抽检数量不可点击
      state.hadSplit = true;
      state.typeEnable.value = true;
      state.groupTypeEnable.value = false;
    }

    //如果是不同物料，无法填写不合格数
    if (!state.isSameCode) {
      state.unqualifiedQuantityEnable.value = false;
      state.abnormalExplanationEnable.value = false;
      state.processingMethodEnable.value = false;
    }

    //是否显示分色按钮
    state.showColor.value = (state.isSameCode && state.hadSplit);
    state.showAllBtn.value = !state.isSameCode;
    state.shortQuantityEnable.value = state.isSameCode;

    //跑马物料无法操作
    if (state.inspectionsListData[0].isCodeRunningMaterial == 'X') {
      state.inspectionEnable.value = false;
      state.unqualifiedQuantityEnable.value = false;
      state.shortQuantityEnable.value = false;
    }
  }

  //暂收单详情数据
  void getTemporary(String jsonDat) {
    state.detailInfo = TemporaryOrderDetailInfo.fromJson(jsonDecode(jsonDat));
    state.ordersMap = [
      for (var item
          in state.detailInfo!.receipt!.where((v) => v.isSelected.value))
        {
          'ZTNO': state.detailInfo!.temporaryNumber ?? '',
          'ZTSEQ': item.temporaryLineNumber ?? '',
        }
    ];
    var name = <String>[]; //子物料名称
    var mainName = <String>[]; //主物料名称
    var waitQty = 0.0; //待检数量

    state.detailInfo!.receipt
        ?.where((data) => data.isSelected.value == true)
        .toList()
        .forEach((info) {
      waitQty = waitQty +
          (info.quantityTemporarilyReceived! - info.inspectionQuantity!);

      if (!name.contains(info.materialCode!)) {
        name.add(info.materialCode!);
      }

      if (!mainName.contains(info.mainMaterialCode!)) {
        mainName.add(info.mainMaterialCode!);
      }
    });

    if (name.length > 1) {
      state.isSizeCode = false;
    } else {
      state.isSizeCode = true;
    }

    if (name.length > 1 && mainName.length > 1) {
      state.isSameCode = false;
      state.shortQuantityEnable.value = false;
      state.isShowTips.value = true; //多种物料的时候提示
    } else {
      state.shortQuantityEnable.value = true;
      state.isShowTips.value = false;
    }

    inspectionQuantityController.text = waitQty.toFixed(3).toShowString();
    state.defectRepairQtyMax.value = waitQty.toFixed(3);
    waitInspectionQuantityController.text = waitQty.toFixed(3).toShowString();
    qualifiedController.text = waitQty.toFixed(3).toShowString();

    if ((state.detailInfo!.receipt?[0].colorSeparation) == 'X') {
      state.inspectionType.value = '全检';
      state.inspectionTypeEnable.value = false; //检验方式不可点击
      state.inspectionEnable.value = false; //检验数量不可点击
      state.waitInputInspectionEnable.value = false; //抽检数量不可点击
      state.hadSplit = true;
    }

    //如果是不同物料，无法填写不合格数
    if (!state.isSameCode) {
      state.inspectionEnable.value = false; //检验数量不可更改
      state.abnormalExplanationEnable.value = false; //异常说明
      state.processingMethodEnable.value = false; //处理方法
      state.showAllBtn.value = true;
    }

    if (state.isSameCode && state.hadSplit) {
      state.showColor.value = true; //是否显示分色按钮
    }
  }

  //有不合格数量或短码走OA （暂收单详情）
  void submitInspectionToOAFromDetail(
    bool labelSubmit,
    String inspectionType,
    String type,
    String groupType, {
    required Function(String)? success,
  }) {
    var upInspectionType = '';
    var upType = '';
    var upGroupType = '';
    var upSubmitGroupType = '';

    if (state.inspectionTypeEnable.value) {
      upInspectionType = inspectionType;
    } else {
      upInspectionType = state.inspectionType.value;
    }

    if (state.typeEnable.value) {
      upType = type;
    } else {
      upType = state.type.value;
    }

    if (state.groupTypeEnable.value) {
      upGroupType = groupType;
    } else {
      upGroupType = state.groupType.value;
    }

    switch (upGroupType) {
      case '无':
        upSubmitGroupType = '';
        break;
      case '面部采购课':
        upSubmitGroupType = '3078';
        break;
      case '底部采购课':
        upSubmitGroupType = '3079';
        break;
      case '采购中心':
        upSubmitGroupType = '3075';
        break;
    }

    httpPost(
      method: webApiAbnormalMaterialQuality,
      loading: 'quality_inspection_submit_abnormal'.tr,
      body: {
        'ApplicantNumber': getUserInfo()!.number, //申报人工号
        'StorageDate': getDateYMD(), //入库日期
        'DeclarationDate': getDateYMD(), //申报日期
        'FactoryModel': state.detailInfo!.receipt //工厂型体
            ?.where((data) => data.isSelected.value == true)
            .toList()[0]
            .factoryModel,
        'DistributiveModel': state.detailInfo!.receipt //分配型体
            ?.where((data) => data.isSelected.value == true)
            .toList()[0]
            .distributiveModel,
        'MaterialName': state.detailInfo!.receipt //物料名称
            ?.where((data) => data.isSelected.value == true)
            .toList()[0]
            .materialName,
        'MaterialCode': state.detailInfo!.receipt //物料编码
            ?.where((data) => data.isSelected.value == true)
            .toList()[0]
            .materialCode,
        'ExceptionDescription': exceptionDescriptionController.text, //异常说明
        'ExceptionType': upType, //异常类别
        'ProcessingMethod': processingMethodController.text, //处理方法
        'Reviewer': reviewerController.text, //审核人
        'AcceptanceUnit': upSubmitGroupType, //受理单位
        'InspectionQuantity': inspectionQuantityController.text, //检验数量
        'ShortCodesNumber': shortQualifiedController.text, //短码数量
        'InspectionUnit': state.detailInfo!.receipt //报检单位
            ?.where((data) => data.isSelected.value == true)
            .toList()[0]
            .commonUnits,
        'Photos': [
          //图片
          for (var pic in state.picture)
            if (pic.typeAdd != '0') {'Photo': pic.photo}
        ],
        'SupplierNumber': state.detailInfo!.supplierNumber,
        'StockInConfirmer': state.detailInfo!.producerNumber, //入库确认人
      },
    ).then((response) {
      if (response.resultCode == resultSuccess) {
        state.toCreateOrderMes = response.message ?? '';
        createInspectionFromDetail(labelSubmit, upInspectionType, upType,
            success: (s) {
          success!.call(s);
        });
      } else {
        errorDialog(
            content: response.message ?? 'quality_inspection_submit_failed'.tr);
      }
    });
  }

  //创建品检单  (暂收单详情)
  void createInspectionFromDetail(
    bool labelSubmit,
    String upInspectionType,
    String upType, {
    required Function(String)? success,
  }) {
    var countQuality = 0.0; //合格数量
    var countUnQuality = 0.0; //不合格数量
    var countShortQuality = 0.0; //短码
    var countWaitQuality =
        waitInspectionQuantityController.text.toDoubleTry(); //抽检数量
    var countInspectionQuality =
        inspectionQuantityController.text.toDoubleTry(); //检验数量

    if (upInspectionType == '抽检') {
      countShortQuality = ((shortQualifiedController.text.toDoubleTry() /
                  waitInspectionQuantityController.text.toDoubleTry()) *
              inspectionQuantityController.text.toDoubleTry())
          .toFixed(3);

      countUnQuality = ((unqualifiedQualifiedController.text.toDoubleTry() /
                  waitInspectionQuantityController.text.toDoubleTry()) *
              inspectionQuantityController.text.toDoubleTry())
          .toFixed(3);

      countQuality = (inspectionQuantityController.text.toDoubleTry() -
              countShortQuality -
              countUnQuality)
          .toFixed(3);
    } else {
      countShortQuality = shortQualifiedController.text.toDoubleTry();
      countUnQuality = unqualifiedQualifiedController.text.toDoubleTry();
      countQuality = qualifiedController.text.toDoubleTry();
    }

    var detailList = state.detailInfo!.receipt!
        .where((data) => data.isSelected.value == true);

    for (var data in detailList) {
      //初始化合格数 不合格 短码
      data.qualifiedQuantity = 0;
      data.unqualifiedQuantity = 0;
      data.missingQuantity = 0;
    }

    if (labelSubmit) {
      if (state.isAllUnQty) {
        for (var subData in detailList) {
          subData.unqualifiedQuantity = subData.quantityTemporarilyReceived;
        }
      } else if (state.isAllShortQty) {
        for (var subData in detailList) {
          subData.missingQuantity = subData.quantityTemporarilyReceived;
        }
      } else {
        //不合格数>0  分配不合格数
        if (countUnQuality > 0) {
          for (var label in state.labelData.where((v) => v.select).toList()) {
            var qty = label.unqualified!;
            detailList
                .where((v) =>
                    v.barCode == label.barCode &&
                    label.instructions!
                        .any((v2) => v2.instruction == v.productionNumber))
                .forEach((subData) {
              if (qty >= subData.quantityTemporarilyReceived!) {
                subData.unqualifiedQuantity =
                    subData.quantityTemporarilyReceived;
                qty = qty.sub(subData.quantityTemporarilyReceived!);
              } else {
                subData.unqualifiedQuantity = qty;
                qty = 0.0;
              }
            });
          }
        }

        if (countShortQuality > 0) {
          for (var label in state.labelData.where((v) => v.select).toList()) {
            var qty = label.short!;
            detailList
                .where((v) =>
                    v.barCode == label.barCode &&
                    label.instructions!
                        .any((v2) => v2.instruction == v.productionNumber))
                .forEach((subData) {
              if (qty >=
                  subData.quantityTemporarilyReceived!
                      .sub(subData.unqualifiedQuantity!)) {
                subData.missingQuantity = subData.quantityTemporarilyReceived!
                    .sub(subData.unqualifiedQuantity!);
                qty = qty.sub(subData.quantityTemporarilyReceived!
                    .sub(subData.unqualifiedQuantity!));
              } else {
                subData.missingQuantity = qty;
                qty = 0.0;
              }
            });
          }
        }

        if (countQuality > 0) {
          for (var data in detailList) {
            //合格数量大于 检验数量-短码-不合格
            if (countQuality >=
                data.quantityTemporarilyReceived!
                    .sub(data.unqualifiedQuantity!)
                    .sub(data.missingQuantity!)) {
              //合格数量= 检验数量-短码-不合格
              data.qualifiedQuantity = data.quantityTemporarilyReceived!
                  .sub(data.unqualifiedQuantity!)
                  .sub(data.missingQuantity!);

              //剩余合格数量=总合格数量-检验数量
              countQuality = countQuality.sub(data.quantityTemporarilyReceived!
                  .sub(data.unqualifiedQuantity!)
                  .sub(data.missingQuantity!));
            } else {
              //合格数量=剩余可分配合格数量
              if (countQuality > 0) {
                data.qualifiedQuantity = countQuality;
                countQuality = 0.0;
              }
            }
          }
        }
      }
    } else {
      if (countQuality > 0) {
        //合格数>0  分配合格数
        for (var data in detailList) {
          //合格数量大于检验数量
          if (countQuality >= data.quantityTemporarilyReceived!) {
            //合格数量=检验数量
            data.qualifiedQuantity = data.quantityTemporarilyReceived;

            //剩余合格数量=总合格数量-检验数量
            countQuality = countQuality.sub(data.quantityTemporarilyReceived!);
          } else {
            //合格数量=剩余可分配合格数量
            if (countQuality > 0) {
              data.qualifiedQuantity = countQuality;
              countQuality = 0.0;
            }
          }
        }
      }

      //不合格数>0  分配不合格数
      if (countUnQuality > 0) {
        for (var data in detailList) {
          //可分配数量=送货数量-合格数量
          var lastQty = (data.quantityTemporarilyReceived!
              .sub(data.qualifiedQuantity!)
              .sub(data.missingQuantity!));
          if (lastQty >= 0) {
            //可分配数量大于0 说明可以进行不合格数量分配
            if (countUnQuality >= lastQty) {
              //不合格数量大于可分配数量
              //不合格数量=可分配数量
              data.unqualifiedQuantity = lastQty;
              //剩余不合格数量=不合格总数-剩余可分配数量
              countUnQuality = countUnQuality.sub(lastQty);
            } else {
              if (countUnQuality > 0) {
                data.unqualifiedQuantity = countUnQuality;
                countUnQuality = 0.0;
              }
            }
          }
        }
      }

      if (countShortQuality > 0) {
        //短码数量大于0 说明可以分配短码
        for (var data in detailList) {
          //剩余可分配数量=送货数量-合格数量-不合格数量

          var lastQty = data.quantityTemporarilyReceived!
              .sub(data.qualifiedQuantity!)
              .sub(data.unqualifiedQuantity!);

          //剩余可分配>0 可以分配短码
          if (lastQty > 0) {
            //短码刷量大于剩余可分配数量
            if (countShortQuality >= lastQty) {
              //本行短码数量=剩余可分配数量
              data.missingQuantity = lastQty;
              //剩余短码数量=总短码数量-剩余可分配数量
              countShortQuality = countShortQuality.sub(lastQty);
            } else {
              //短码数量=剩余短码数量
              data.missingQuantity = countShortQuality;
              countShortQuality = 0;
            }
          }
        }
      }
    }

    //抽检数量大于0
    if (countWaitQuality > 0) {
      for (var data in detailList) {
        //抽检数 大于 带过来的抽检数
        if (countWaitQuality >= data.inspectionQuantity!) {
          //抽检数量 == 抽检数量
          data.samplingQuantity = data.inspectionQuantity;

          //剩余抽检数量=总抽检数量-抽检数量
          countWaitQuality = countWaitQuality.sub(data.inspectionQuantity!);
        } else {
          //抽检数量=剩余抽检数量
          data.samplingQuantity = countWaitQuality;
        }
      }
    }

    //检验数量大于0
    if (countInspectionQuality > 0) {
      for (var data in detailList) {
        if (countInspectionQuality >= data.inspectionQuantity!) {
          //检验数量 == 检验数量
          data.inspectionQuantity = data.inspectionQuantity;

          //剩余检验数量=总检验数量-检验数量
          countInspectionQuality =
              countInspectionQuality.sub(data.inspectionQuantity!);
        } else {
          //检验数量=剩余检验数量
          data.inspectionQuantity = countInspectionQuality;
        }
      }
    }

    var reason = '';
    reason = exceptionDescriptionController.text;
    if (unqualifiedQualifiedController.text.toDoubleTry() > 0) {
      reason = '$reason,不合格数量：${unqualifiedQualifiedController.text}';
    }
    if (shortQualifiedController.text.toDoubleTry() > 0) {
      reason = '$reason,短码数量：${shortQualifiedController.text}';
    }
    reason = '$reason,${processingMethodController.text}';

    var items = <Map>[];
    var defectRepairCount = defectRepairCountController.text.toDoubleTry();
    for (var item in detailList.where((v) => v.isSelected.value)) {
      var drc = 0.0;
      if (defectRepairCount > (item.quantityTemporarilyReceived ?? 0.0)) {
        drc = (item.quantityTemporarilyReceived ?? 0.0);
        defectRepairCount = defectRepairCount.sub(drc);
      } else {
        drc = defectRepairCount;
        defectRepairCount = 0.0;
      }
      items.add({
        'BasicQuantity': item.basicQuantity,
        'BasicUnit': item.basicUnits,
        'Coefficient': item.coefficient,
        'CommonUnits': item.commonUnits,
        'DistributiveForm': item.distributiveModel,
        'FactoryType': item.factoryModel,
        'InspectionMethod': upInspectionType,
        'InspectionQuantity': item.quantityTemporarilyReceived,
        'MaterialCode': item.materialCode,
        'PlanLineNumber': item.planningLineNumber,
        'PurchaseDocumentItemNumber': item.purchaseOrderLineNumber,
        'PurchaseVoucherNo': item.contractNo,
        'QualifiedQuantity': item.qualifiedQuantity,
        'Remarks': item.remarks,
        'SalesAndDistributionVoucherNumber': item.productionNumber,
        'SamplingQuantity': item.quantityTemporarilyReceived,
        'SamplingRatio': '',
        'ShortCodesNumber': item.missingQuantity,
        'StorageQuantity': '',
        'TemporaryCollectionBankNo': item.temporaryLineNumber,
        'TemporaryReceiptNo': state.detailInfo!.temporaryNumber, //暂收单号
        'UnqualifiedQuantity': item.unqualifiedQuantity,
        'DeleteReason': '',
        'DeletedBy': '',
        'InspectionLineNumber': '',
        'InspectionOrderNo': '',
        'ZdefQty': drc.toShowString(),
      });
    }
    httpPost(
      method: webApiCreateInspection,
      loading: 'quality_inspection_create_inspection'.tr,
      body: {
        'MES_IdS': getUserInfo()!.userID,
        'MES_Heads': [
          {
            'CompanyCode': state.detailInfo!.companyNumber,
            'Creator': getUserInfo()!.number,
            'Factory': state.detailInfo!.factoryNumber,
            'IsConcessive': state.compromise.value ? 'X' : '',
            'ModifiedBy': '',
            'Remarks': state.detailInfo!.remarks,
            'SourceOrderType': state.detailInfo!.sourceType,
            'SupplierAccountNumber': state.detailInfo!.supplierNumber,
            'DeletedBy': '',
            'InspectionOrderNo': '',
          }
        ],
        'MES_Items': items,
        'MES_Items2': [
          for (var _ in detailList)
            {
              'UnqualifiedGroup': upType,
              'UnqualifiedReason': reason,
              'SourceNumber': state.toCreateOrderMes,
              'AvailAbility': availabilityController.text,
              'ExptypeTxt': ngController.text,
              'TreatMethod': processingMethodController.text,
              'UnqualifiedType': '0'
            }
        ],
        'MES_Items3': [
          for (var item in state.inspectionColorList)
            {
              'Batch': item.batch,
              'ColorSeparationQuantity': item.qty,
              'Creator': getUserInfo()!.number,
              'PurchaseVoucherNo': detailList.toList()[0].contractNo,
              'PurchaseDocumentItemNumber':
                  detailList.toList()[0].purchaseOrderLineNumber,
              'SalesAndDistributionVoucherNumber':
                  detailList.toList()[0].productionNumber,
              'FactoryType': detailList.toList()[0].factoryModel,
              'MaterialCode': detailList.toList()[0].materialCode,
              'BasicUnit': detailList.toList()[0].basicUnits,
              'BasicQuantity': detailList.toList()[0].basicQuantity,
              'Coefficient': detailList.toList()[0].coefficient,
              'CommonUnits': detailList.toList()[0].commonUnits,
            }
        ],
        'MES_Items4': [],
        'MES_Items5': labelSubmit
            ? [
                for (var item
                    in state.labelData.where((v) => v.select).toList())
                  {
                    'TagId': item.barCode,
                    'TagItemNo': item.number,
                    'PieceNo': item.label,
                    'UnqualifiedQuantity': item.unqualified,
                    'Ladevol': item.volume,
                    'Brgew': item.grossWeight,
                    'Ntgew': item.netWeight,
                    'ShortCodesNumber': item.short,
                  }
              ]
            : []
      },
    ).then((response) {
      if (response.resultCode == resultSuccess) {
        success!
            .call(response.message ?? 'quality_inspection_create_success'.tr);
      } else {
        errorDialog(
            content: response.message ?? 'quality_inspection_create_fail'.tr);
      }
    });
  }

  //修改贴标数据
  void changeLabel({
    required int position,
    required double changeQty,
    required double changeShort,
    required double changeVolume,
    required double changeGrossWeight,
    required double changeNetWeight,
  }) {
    state.labelData[position].unqualified = changeQty;
    state.labelData[position].short = changeShort;
    state.labelData[position].volume = changeVolume;
    state.labelData[position].grossWeight = changeGrossWeight;
    state.labelData[position].netWeight = changeNetWeight;
    refreshLabel();
  }

  //提交要品检的贴标信息
  bool submitSelect() {
    if (state.labelData.none((data) => data.select)) {
      showSnackBar(
          message: 'stuff_quality_inspection_please_select_data_submit'.tr);
      return false;
    } else {
      var list =
          state.labelData.where((data) => data.select && data.barCode != '合计');
      var allUnQty = list
          .map((v) => v.unqualified ?? 0)
          .reduce((a, b) => a.add(b))
          .toFixed(3);
      var allShort =
          list.map((v) => v.short ?? 0).reduce((a, b) => a.add(b)).toFixed(3);
      debugPrint('allUnQty:$allUnQty,allShort:$allShort');
      if (allUnQty != state.labelUnQty || allShort != state.labelShortQty) {
        showSnackBar(
            message: 'stuff_quality_inspection_label_qty_not_match'.tr);
        return false;
      } else {
        return true;
      }
    }
  }

  //全部不合格 / 全部短码（合计行除外）
  void selectAllUnqualified(bool isAll) {
    var selectedData =
        state.labelData.where((data) => data.select && data.barCode != '合计');
    if (selectedData.isNotEmpty) {
      // 有勾选：只修改已勾选的非合计行
      for (var subData in selectedData) {
        if (isAll) {
          subData.unqualified = subData.boxQty;
          subData.short = 0;
        } else {
          subData.unqualified = 0;
          subData.short = subData.boxQty;
        }
      }
    } else {
      // 未勾选：全选非合计行并修改
      for (var subData
          in state.labelData.where((data) => data.barCode != '合计')) {
        subData.select = true;
        if (isAll) {
          subData.unqualified = subData.boxQty;
          subData.short = 0;
        } else {
          subData.short = subData.boxQty;
          subData.unqualified = 0;
        }
      }
    }
    refreshLabel();
  }

  //计算合计，刷新界面
  void refreshLabel() {
    var data = state.labelData.firstWhere((data) => data.barCode == '合计');
    data.short = state.labelData
        .where((data) => data.barCode != '合计')
        .map((v) => v.short ?? 0)
        .reduce((a, b) => a.add(b));
    data.unqualified = state.labelData
        .where((data) => data.barCode != '合计')
        .map((v) => v.unqualified ?? 0)
        .reduce((a, b) => a.add(b));
    state.labelData.refresh();
  }

  void getHandleType() {
    sapPost(
      loading: 'quality_inspection_handle_type'.tr,
      method: webApiForDivision,
      body: {"I_DOMNAME": "ZTREATMETHOD", "I_LANG": "1"},
    ).then((response) {
      if (response.resultCode == resultSuccess) {
        var list = <SapQualityInspectionTypeInfo>[
          for (var i = 0; i < response.data.length; ++i)
            SapQualityInspectionTypeInfo.fromJson(response.data[i])
        ];
        //创建选择器控制器
        var controller = FixedExtentScrollController(
          initialItem: 0,
        );
        //创建取消按钮
        var cancel = TextButton(
          onPressed: () {
            Get.back();
          },
          child: Text(
            'dialog_default_cancel'.tr,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 20,
            ),
          ),
        );
        //创建确认按钮
        var confirm = TextButton(
          onPressed: () {
            Get.back();
            processingMethodController.text =
                list[controller.selectedItem].name!;
          },
          child: Text(
            'dialog_default_confirm'.tr,
            style: const TextStyle(
              color: Colors.blueAccent,
              fontSize: 20,
            ),
          ),
        );
        //创建底部弹窗
        showPopup(Column(
          children: <Widget>[
            //选择器顶部按钮
            Container(
              height: 45,
              color: Colors.grey[200],
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [cancel, confirm],
              ),
            ),
            //选择器主体
            Expanded(
              child: getCupertinoPicker(
                items: list.map((data) {
                  return Center(child: Text(data.name!));
                }).toList(),
                controller: controller,
              ),
            )
          ],
        ));
      } else {
        errorDialog(content: response.message);
      }
    });
  }

  void getNgType() {
    sapPost(
      loading: 'quality_inspection_handle_type'.tr,
      method: webApiForDivision,
      body: {"I_DOMNAME": "ZEXPTYP", "I_LANG": "1"},
    ).then((response) {
      if (response.resultCode == resultSuccess) {
        var list = <SapQualityInspectionTypeInfo>[
          for (var i = 0; i < response.data.length; ++i)
            SapQualityInspectionTypeInfo.fromJson(response.data[i])
        ];

        // 多选核心：记录选中的项
        final selectedList = <SapQualityInspectionTypeInfo>[];

        // 创建底部多选弹窗
        Get.bottomSheet(
          StatefulBuilder(
            // 必须用 StatefulBuilder 才能在弹窗内刷新选中状态
            builder: (context, setBottomSheetState) {
              return Container(
                height: Get.height * 0.7,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Column(
                  children: [
                    // 顶部取消/确认
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: () => Get.back(),
                          child: Text(
                            'dialog_default_cancel'.tr,
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 18),
                          ),
                        ),
                        Text(
                          'stuff_quality_inspection_select_ng_type'.tr,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w500),
                        ),
                        TextButton(
                          onPressed: () {
                            Get.back();
                            // 多选结果处理
                            if (selectedList.isNotEmpty) {
                              // 把多选的名称用逗号拼接显示在输入框
                              ngController.text =
                                  selectedList.map((e) => e.name).join(', ');
                            }
                          },
                          child: Text(
                            'dialog_default_confirm'.tr,
                            style: const TextStyle(
                                color: Colors.blueAccent, fontSize: 18),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 1),
                    // 多选列表主体
                    Expanded(
                      child: ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final item = list[index];
                          final isSelected = selectedList.contains(item);
                          return CheckboxListTile(
                            title: Text(item.name ?? ''),
                            value: isSelected,
                            onChanged: (value) {
                              setBottomSheetState(() {
                                if (value == true) {
                                  selectedList.add(item);
                                } else {
                                  selectedList.remove(item);
                                }
                              });
                            },
                            contentPadding: EdgeInsets.zero,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          backgroundColor: Colors.black.withValues(alpha: 0.5),
          isDismissible: true,
          enableDrag: true,
        );
      } else {
        errorDialog(content: response.message);
      }
    });
  }

  void inputDefectRepairQty(double qty) {
    state.defectRepairQty.value = qty;
    if (qty == 0) {
      ngController.text = '';
    }
  }

  void countDefectRepair(double d) {
    defectRepairCountController.text = (1.0 - d.div(100.0))
        .mul(inspectionQuantityController.text.toDoubleTry())
        .toFixed(2)
        .toShowString();
  }
}
