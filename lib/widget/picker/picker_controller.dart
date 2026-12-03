import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/base_data.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';

import 'picker_item.dart';

/// 选择器数据源类型（决定默认按钮文案与拉取数据的接口）
///
/// 使用说明：业务侧一般无需直接传该值，而是在使用具体控制器时通过 `super(PickerType.xxx)` 指定；
/// [ghost] 为占位类型（无数据、按钮显示默认文案）。
enum PickerType {
  ghost,
  sapSupplier,
  sapCompany,
  sapFactory,
  sapWorkCenter,
  sapDepartment,
  sapProcessFlow,
  sapMachine,
  sapWorkCenterNew,
  sapGroup,
  sapFactoryWarehouse,
  sapWarehouseStorageLocation,
  mesWorkShop,
  mesDepartment,
  mesOrganization,
  mesProcessFlow,
  mesProductionReportType,
  mesMoldingPackAreaReportType,
  mesGroup,
  date,
  startDate,
  endDate,
  mesStockList,
  mesBillStockList,
  mesProductionStockList,
  sapDestination,
  sapDivision
}

/// 选择器控制器基类：负责按 [PickerType] 拉取候选数据并提供默认按钮文案
///
/// 使用说明：
/// - 一般不直接使用，业务代码用其子类：[OptionsPickerController]、[LinkOptionsPickerController]、
///   [DatePickerController]、[CheckBoxPickerController]；
/// - [getButtonName] 会根据类型返回多语言按钮文案（如「供应商」「工厂」），
///   子类可用 `buttonName` 覆盖；
/// - [hasAll] 为 true 时会在候选列表首位插入「全部」选项；
/// - [getDataList] 按类型分发到对应的 `getXxx()` 接口方法，子类通过 `getData` 传入自定义取数逻辑。
abstract class PickerController {
  /// 数据源类型（默认文案与默认取数依据）
  late PickerType pickerType;

  /// 是否在候选列表首位加入「全部」选项
  late bool hasAll;

  /// 创建控制器
  ///
  /// [pickerType] 数据源类型；[hasAll] 是否加入「全部」选项，默认 false。
  PickerController(this.pickerType, {this.hasAll = false});

  String getButtonName() {
    switch (pickerType) {
      case PickerType.sapSupplier:
        return 'picker_type_sap_supplier'.tr;
      case PickerType.sapCompany:
        return 'picker_type_sap_company'.tr;
      case PickerType.sapFactory:
        return 'picker_type_sap_factory'.tr;
      case PickerType.sapWorkCenter:
        return 'picker_type_sap_work_center'.tr;
      case PickerType.sapDepartment:
        return 'picker_type_sap_department'.tr;
      case PickerType.sapProcessFlow:
        return 'picker_type_sap_process_flow'.tr;
      case PickerType.sapMachine:
        return 'picker_type_sap_machine'.tr;
      case PickerType.sapWorkCenterNew:
        return 'picker_type_sap_work_center_new'.tr;
      case PickerType.sapGroup:
        return 'picker_type_sap_group'.tr;
      case PickerType.sapFactoryWarehouse:
        return 'picker_type_sap_factory_warehouse'.tr;
      case PickerType.sapWarehouseStorageLocation:
        return 'picker_type_sap_warehouse_storage_location'.tr;
      case PickerType.mesWorkShop:
        return 'picker_type_mes_work_shop'.tr;
      case PickerType.mesDepartment:
        return 'picker_type_mes_department'.tr;
      case PickerType.mesOrganization:
        return 'picker_type_mes_organization'.tr;
      case PickerType.mesProcessFlow:
        return 'picker_type_mes_process_flow'.tr;
      case PickerType.mesProductionReportType:
        return 'picker_type_mes_production_report_type'.tr;
      case PickerType.mesMoldingPackAreaReportType:
        return 'picker_type_mes_molding_pack_area_report_type'.tr;
      case PickerType.mesGroup:
        return 'picker_type_mes_group'.tr;
      case PickerType.date:
        return 'picker_type_date'.tr;
      case PickerType.startDate:
        return 'picker_type_start_date'.tr;
      case PickerType.endDate:
        return 'picker_type_end_date'.tr;
      case PickerType.mesStockList:
        return 'picker_type_mes_stock_list'.tr;
      case PickerType.mesBillStockList:
        return 'picker_type_order_stock_list'.tr;
      case PickerType.mesProductionStockList:
        return 'picker_type_order_stock_list'.tr;
      case PickerType.sapDestination:
        return 'picker_type_sap_destination'.tr;
      case PickerType.sapDivision:
        return 'picker_type_sap_division'.tr;
      default:
        return 'Picker';
    }
  }

  Future getDataList() async {
    switch (pickerType) {
      case PickerType.sapSupplier:
        return getSapSupplier();
      case PickerType.sapCompany:
        return getSapCompany();
      case PickerType.sapFactory:
        return getSapFactory();
      case PickerType.sapWorkCenter:
        return getSapWorkCenter();
      case PickerType.sapDepartment:
        return getSapDepartment();
      case PickerType.sapProcessFlow:
        return getSapProcessFlow();
      case PickerType.sapMachine:
        return getSapMachine();
      case PickerType.sapWorkCenterNew:
        return getSapWorkCenterNew();
      case PickerType.sapGroup:
        return getSapGroup();
      case PickerType.sapFactoryWarehouse:
        return getSapFactoryAndWarehouse();
      case PickerType.sapWarehouseStorageLocation:
        return getSapWarehouseStorageLocation();
      case PickerType.mesWorkShop:
        return getMesWorkShop();
      case PickerType.mesDepartment:
        return getMesDepartment();
      case PickerType.mesOrganization:
        return getMesOrganization();
      case PickerType.mesProcessFlow:
        return getMesProcessFlow();
      case PickerType.mesProductionReportType:
        return getMesProductionReportType();
      case PickerType.mesMoldingPackAreaReportType:
        return getMesMoldingPackArea();
      case PickerType.mesGroup:
        return getMeGroup();
      case PickerType.mesStockList:
        return getMesStockList();
      case PickerType.mesBillStockList:
        return getOrderStockList();
      case PickerType.mesProductionStockList:
        return getProductionStockList();
      case PickerType.sapDestination:
        return getSapDestination();
      case PickerType.sapDivision:
        return getSapDivision();
      default:
        return 'picker_type_error'.tr;
    }
  }

  //获取Sap供应商列表
  Future<Object?>? getSapSupplier() async {
    var response = await httpGet(method: webApiPickerSapSupplier);
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll)
            PickerSapSupplier(name: 'common_all'.tr, supplierNumber: '')
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapSupplier.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Sap公司列表
  Future getSapCompany() async {
    var response = await httpGet(method: webApiPickerSapCompany);
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapCompany.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Sap厂区列表
  Future getSapFactory() async {
    var response = await httpGet(method: webApiPickerSapFactory);
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll) PickerSapFactory(name: 'common_all'.tr, number: 0)
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapFactory.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Sap工作中心列表
  Future getSapWorkCenter() async {
    var response = await httpGet(method: webApiPickerSapWorkCenter);
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll) PickerSapWorkCenter(name: 'common_all'.tr, number: '')
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapWorkCenter.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Sap部门列表
  Future getSapDepartment() async {
    var response = await httpGet(method: webApiPickerSapDepartment);
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll)
            PickerSapDepartment(
                name: 'common_all'.tr, departmentId: 0, number: '')
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapDepartment.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Mes车间列表
  Future getMesWorkShop() async {
    var response = await httpGet(method: webApiPickerMesWorkShop);
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll)
            PickerMesWorkShop(
                name: 'common_all'.tr, number: '', processFlowId: 0)
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerMesWorkShop.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Mes部门列表
  Future getMesDepartment() async {
    var response = await httpGet(
      method: webApiPickerMesDepartment,
      params: {'OrganizeID': userInfo?.organizeID ?? -1},
    );
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll)
            PickerMesDepartment(
                name: 'common_all'.tr, number: '', departmentId: 0)
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerMesDepartment.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Mes组织列表
  Future getMesOrganization() async {
    var response = await httpGet(method: webApiPickerMesOrganization);
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll)
            PickerMesOrganization(
                itemId: 0,
                code: '',
                name: 'common_all'.tr,
                number: '',
                adminOrganizeId: 0)
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerMesOrganization.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Sap制程列表
  Future getSapProcessFlow() async {
    var response = await httpGet(method: webApiPickerSapProcessFlow);
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll) PickerSapProcessFlow(name: 'common_all'.tr, number: '')
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapProcessFlow.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Mes制程列表
  Future getMesProcessFlow() async {
    var response = await httpGet(method: webApiPickerMesProcessFlow);
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll) PickerMesProcessFlow(name: '', processFlowId: 0)
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerMesProcessFlow.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Mes生产计件报表类型
  Future getMesProductionReportType() async {
    var response = await httpGet(
      method: webApiGetProductionReportType,
      params: {'SearchType': 'app'},
    );
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll)
            PickerMesProductionReportType(itemID: 0, itemName: 'common_all'.tr)
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerMesProductionReportType.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Sap机台列表
  Future getSapMachine() async {
    var response = await httpGet(
      method: webApiPickerSapMachine,
      params: {'EmpID': userInfo?.empID ?? 0},
    );
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll)
            PickerSapMachine(
              id: 0,
              number: '',
              name: 'common_all'.tr,
              sapNumber: '',
              sapCostCenterNumber: '',
              deptID: 0,
            )
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapMachine.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Sap工作中心(新)列表
  Future getSapWorkCenterNew() async {
    var response = await httpGet(
      method: webApiPickerSapWorkCenterNew,
      params: {
        'ShowType': 'GetWorkcenterAndDevices',
        'UserID': userInfo?.userID ?? 0,
      },
    );
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll)
            PickerSapWorkCenterNew(
                name: 'common_all'.tr, number: '', departmentID: -1)
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapWorkCenterNew.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Sap组别列表
  Future getSapGroup() async {
    var response = await httpGet(
      method: webApiPickerSapGroup,
      params: {'EmpID': userInfo?.empID ?? 0},
    );
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll) PickerSapGroup(name: 'common_all'.tr, itemId: 0)
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapGroup.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Sap工厂及仓库列表
  Future getSapFactoryAndWarehouse() async {
    var response = await httpGet(method: webApiPickerSapFactoryAndWarehouse);
    if (response.resultCode == resultSuccess) {
      try {
        List<LinkPickerItem> list = [
          if (hasAll)
            PickerSapFactoryAndWarehouse(
              name: 'common_all'.tr,
              number: '',
              warehouseList: [
                PickerSapWarehouse(
                  warehouseName: 'common_all'.tr,
                  warehouseNumber: '',
                  warehouseId: '',
                )
              ],
            )
        ];

        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapFactoryAndWarehouse.fromJson,
          ),
        ));
        if (hasAll) {
          for (var v in list) {
            (v as PickerSapFactoryAndWarehouse).warehouseList = [
              PickerSapWarehouse(
                warehouseName: 'common_all'.tr,
                warehouseNumber: '',
                warehouseId: '',
              ),
              ...v.warehouseList!
            ];
          }
        }
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Mes包装区域列表
  Future getMesMoldingPackArea() async {
    var response = await httpGet(method: webApiGetPickerMesMoldingPackArea);
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll) PickerMesMoldingPackArea(id: 0, name: 'common_all'.tr)
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerMesMoldingPackArea.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Sap仓库库位列表
  Future getSapWarehouseStorageLocation() async {
    var response = await httpGet(
      method: webApiPickerSapWarehouseStorageLocation,
      params: {
        'factory': userInfo?.sapFactory,
        'warehouse': userInfo?.defaultStockNumber,
      },
    );
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapWarehouseLocation.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Sap仓库库位列表
  Future getMeGroup() async {
    var response = await httpGet(
      method: webApiPickerMesGroup,
      params: {'UserID': userInfo?.userID},
    );
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll)
            PickerMesGroup(
              departmentID: 0,
              departmentNumber: '',
              departmentName: 'common_all'.tr,
            )
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerMesGroup.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取Mes仓库
  Future getMesStockList() async {
    var response = await httpGet(method: webApiPickerMesStockList, params: {
      'OrganizeID': userInfo?.organizeID,
    });
    if (response.resultCode == resultSuccess) {
      try {
        List<LinkPickerItem> list = [
          if (hasAll)
            MesStockInfo(
              itemID: -1,
              name: 'common_all'.tr,
              stockList: [StockItem(itemID: -1, name: 'common_all'.tr)],
            )
        ];
        list.addAll(await compute(
          parseJsonToList<MesStockInfo>,
          ParseJsonParams<MesStockInfo>(
            response.data,
            MesStockInfo.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取单据对应仓库列表
  Future getOrderStockList() async => _formatMesStockData(
        await httpGet(
          method: webApiPickerOrderStockList,
          params: {
            'UserID': userInfo?.userID,
            'ReportType': 1,
          },
        ),
      );

  //获取生产扫码入库对应仓库列表
  Future getProductionStockList() async => _formatMesStockData(
        await httpGet(
          method: webApiPickerOrderStockList,
          params: {
            'UserID': userInfo?.userID,
            'ReportType': 106,
          },
        ),
      );

  Future _formatMesStockData(BaseData response) async {
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            OrderStockItem.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取sap目的地列表
  Future getSapDestination() async {
    var response = await sapGet(method: webApiSapGetDestination);
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapDestination.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }

  //获取sap事业部
  Future getSapDivision() async {
    var response = await sapGet(method: webApiForDivision, body: {
      'I_DOMNAME': 'ZDIVISION',
      'I_LANG': 1,
    });
    if (response.resultCode == resultSuccess) {
      try {
        List<PickerItem> list = [
          if (hasAll)
            PickerSapDivision(divisionId: '', divisionName: 'common_none'.tr)
        ];
        list.addAll(await compute(
          parseJsonToList,
          ParseJsonParams(
            response.data,
            PickerSapDivision.fromJson,
          ),
        ));
        return list;
      } on Error catch (e) {
        logger.e(e);
        return 'json_format_error'.tr;
      }
    } else {
      return response.message;
    }
  }
}

/// 单列选择器控制器（配合 `OptionsPicker` 使用）
///
/// 使用说明：
/// - 创建时不会立刻请求数据，`OptionsPicker` 构造时才调用 [getData]；
/// - [saveKey] 非空时按选项 `pickerId()` 持久化上次选择，下次进入自动回选；
/// - [initId] 非空时优先按该编号定位选中项（优先级高于 [saveKey] 的缓存值）；
/// - [onSelected] 在初始化/回选时触发一次，[onChanged] 在用户主动切换时触发；
/// - [search] 按 `toShow()` 做忽略大小写的包含匹配。
///
/// 示例：
/// ```dart
/// final factoryPicker = OptionsPickerController(
///   PickerType.sapFactory,
///   saveKey: 'sap_factory',
///   onChanged: (item) => query(),
/// );
/// ```
class OptionsPickerController extends PickerController {
  /// 当前选中项名称（响应式，可直接展示）
  var selectedName = ''.obs;

  /// 当前选中项编号（响应式）
  var selectedId = ''.obs;

  /// 加载中/加载失败的提示文案（空串表示有数据或加载成功）
  var loadingError = ''.obs;

  /// 是否可用，false 时 `OptionsPicker` 点击不响应且按钮置灰
  var enable = true.obs;

  /// 当前搜索关键字
  String searchText = '';

  /// 本地持久化 key，为空表示不缓存选择
  final String? saveKey;

  /// 自定义按钮文字，为空时按 [pickerType] 生成多语言文案
  final String? buttonName;

  /// 自定义取数逻辑，返回 `List<PickerItem>` 或错误文案 String；为空走默认接口
  final Future Function()? dataList;

  /// 全量候选数据
  List<PickerItem> pickerData = [];

  /// 当前展示（过滤后）的候选数据
  RxList<PickerItem> pickerItems = <PickerItem>[].obs;

  /// 当前选中项在 `pickerData` 中的下标
  var selectItem = 0;

  /// 用户主动切换选项后的回调
  final Function(PickerItem)? onChanged;

  /// 初始化/回选完成时的回调（含首次加载）
  final Function(PickerItem)? onSelected;

  /// 期望初始选中的编号
  String initId;

  /// 数据是否已就绪（有候选项）
  bool isReady() => pickerItems.isNotEmpty;

  /// 创建单列选择器控制器
  ///
  /// [pickerType] 数据源类型；[hasAll] 是否加「全部」；其余参数见各字段说明。
  OptionsPickerController(
    super.pickerType, {
    super.hasAll,
    this.saveKey,
    this.buttonName,
    this.dataList,
    this.onChanged,
    this.onSelected,
    this.initId = '',
  });

  void select(int item) {
    selectedName.value = pickerItems[item].pickerName();
    selectedId.value = pickerItems[item].pickerId();
    selectItem = pickerData.indexWhere((v) => v.pickerId() == selectedId.value);
    if (saveKey != null && saveKey!.isNotEmpty) {
      spSave(saveKey!, pickerItems[item].pickerId());
    }
    onSelected?.call(pickerData[selectItem]);
    onChanged?.call(pickerData[selectItem]);
  }

  Future<void> search(String text) async {
    searchText = text;
    if (text.trim().isEmpty) {
      pickerItems.value = pickerData;
    } else {
      pickerItems.value = pickerData
          .where(
            (v) => v.toShow().toUpperCase().contains(text.toUpperCase()),
          )
          .toList();
    }
  }

  PickerItem getPickItem() => pickerItems[selectItem];

  int getSave() {
    var select = selectItem;
    if (initId.isEmpty) {
      if (saveKey != null && saveKey!.isNotEmpty) {
        var save = spGet(saveKey!);
        if (save != null && save.isNotEmpty) {
          var find1 =
              pickerItems.indexWhere((element) => element.pickerId() == save);
          if (find1 >= 0) {
            select = find1;
          }
        }
      }
    } else {
      var index = pickerItems.indexWhere((v) => v.pickerId() == initId);
      if (index != -1) select = index;
    }
    return select;
  }

  void getData() {
    if (pickerItems.isEmpty) {
      loadingError.value = 'picker_loading'.tr;
      Future fun = dataList?.call() ?? getDataList();
      fun.then((value) {
        if (value is List<PickerItem>) {
          loadingError.value = '';
          pickerData = value;
          pickerItems.value = value;
          if (value.isNotEmpty) {
            var save = getSave();
            selectedName.value = pickerItems[save].pickerName();
            selectedId.value = pickerItems[save].pickerId();
            selectItem = save;
            onSelected?.call(pickerItems[selectItem]);
          }
        } else {
          loadingError.value = value as String;
        }
      });
    }
  }
}

/// 二级联动选择器控制器（配合 `LinkOptionsPicker` 使用）
///
/// 使用说明：
/// - 数据项需为 `LinkPickerItem`（主项带 `subList()` 子项）；
/// - [pickerItems1] 为主项列表，[pickerItems2] 为当前主项下的子项列表；
/// - 选中结果通过 [onChanged] / [onSelected] 以「主项 + 子项」两个参数抛出；
/// - [saveKey] 同时缓存主项与子项编号，下次进入自动回选。
///
/// 示例：
/// ```dart
/// final fwPicker = LinkOptionsPickerController(
///   PickerType.sapFactoryWarehouse,
///   saveKey: 'factory_warehouse',
/// );
/// ```
class LinkOptionsPickerController extends PickerController {
  /// 当前选中项名称（响应式展示用）
  var selectedName = ''.obs;

  /// 加载提示/错误文案
  var loadingError = ''.obs;

  /// 是否可用
  var enable = true.obs;

  /// 全量主项数据
  List<LinkPickerItem> pickerData = [];

  /// 主项列表（响应式，随搜索变化）
  RxList<PickerItem> pickerItems1 = <PickerItem>[].obs;

  /// 当前主项对应的子项列表
  RxList<PickerItem> pickerItems2 = <PickerItem>[].obs;

  /// 搜索关键字
  String searchText = '';

  /// 当前主项下标
  var selectItem1 = 0;

  /// 当前子项下标
  var selectItem2 = 0;

  /// 本地持久化 key
  final String? saveKey;

  /// 自定义按钮文字
  final String? buttonName;

  /// 自定义取数逻辑
  final Future? dataList;

  /// 用户切换后的回调（主项, 子项）
  final Function(PickerItem, PickerItem)? onChanged;

  /// 初始化/回选完成回调（主项, 子项）
  final Function(PickerItem, PickerItem)? onSelected;

  /// 数据是否已就绪
  bool isReady() => pickerData.isNotEmpty;

  LinkOptionsPickerController(
    super.pickerType, {
    super.hasAll,
    this.saveKey,
    this.buttonName,
    this.dataList,
    this.onChanged,
    this.onSelected,
  });

  PickerItem getPickItem1() => pickerData[selectItem1];

  PickerItem getPickItem2() => pickerData[selectItem1].subList()[selectItem2];

  void select(int item1, int item2) {
    if (pickerItems1.isEmpty) return;
    var pick1 = pickerItems1[item1];
    var pick2 = pickerItems2[item2];
    selectedName.value = '${pick1.pickerName()}-${pick2.pickerName()}';
    selectItem1 =
        pickerData.indexWhere((v) => v.pickerId() == pick1.pickerId());
    selectItem2 = pickerData[selectItem1]
        .subList()
        .indexWhere((v) => v.pickerId() == pick2.pickerId());
    if (saveKey != null && saveKey!.isNotEmpty) {
      spSave(saveKey!, '${pick1.pickerId()}@@@${pick2.pickerId()}');
    }
    onSelected?.call(getPickItem1(), getPickItem2());
    onChanged?.call(getPickItem1(), getPickItem2());
  }

  void refreshItem2(int index) {
    if (searchText.isNotEmpty) {
      var list = (pickerItems1[index] as LinkPickerItem).subList();
      var searchList = list
          .where((v) =>
              v.toShow().toUpperCase().contains(searchText.toUpperCase()))
          .toList();
      if (searchList.isEmpty) {
        pickerItems2.value = list;
      } else {
        pickerItems2.value = searchList;
      }
    } else {
      pickerItems2.value = (pickerItems1[index] as LinkPickerItem).subList();
    }
  }

  List<int> getSave() {
    var select1 = selectItem1;
    var select2 = selectItem2;
    if (saveKey != null && saveKey!.isNotEmpty) {
      String? key = spGet(saveKey!);
      if (key != null && key.contains('@@@')) {
        var save = key.split('@@@');
        if (save.length == 2) {
          var find1 =
              pickerData.indexWhere((element) => element.pickerId() == save[0]);
          if (find1 >= 0) {
            select1 = find1;
            var list = pickerData[find1].subList();
            if (list.isNotEmpty) {
              var find2 =
                  list.indexWhere((element) => element.pickerId() == save[1]);
              if (find2 >= 0) {
                select2 = find2;
              }
            }
          }
        }
      }
    }
    return [select1, select2];
  }

  void getData() {
    if (pickerItems1.isEmpty && pickerItems2.isEmpty) {
      loadingError.value = 'picker_loading'.tr;
      Future fun = dataList ?? getDataList();
      fun.then((value) {
        if (value is List<LinkPickerItem>) {
          loadingError.value = '';
          pickerData = value;
          pickerItems1.value = pickerData;
          if (pickerData.length > 1) {
            var save = getSave();
            selectItem1 = save[0];
            selectItem2 = save[1];
            var pick1 = pickerItems1[selectItem1];
            pickerItems2.value = pickerData[selectItem1].subList();
            var pick2 = pickerItems2[selectItem2];
            selectedName.value = '${pick1.pickerName()}-${pick2.pickerName()}';
            onSelected?.call(getPickItem1(), getPickItem2());
          }
        } else {
          loadingError.value = value as String;
        }
      });
    }
  }

  void search(String text) {
    searchText = text;
    if (text.trim().isEmpty && pickerData.isNotEmpty) {
      pickerItems1.value = pickerData;
      pickerItems2.value = pickerData[selectItem1].subList();
    } else {
      pickerItems1.value = pickerData
          .where(
            (v1) =>
                v1.toShow().toUpperCase().contains(text.toUpperCase()) ||
                v1.subList().any((v2) =>
                    v2.toShow().toUpperCase().contains(text.toUpperCase())),
          )
          .toList();
      if (pickerItems1.isNotEmpty) {
        pickerItems2.value = (pickerItems1.first as LinkPickerItem)
            .subList()
            .where((v) => v.toShow().toUpperCase().contains(text.toUpperCase()))
            .toList();
      } else {
        pickerItems2.value = [];
      }
    }
  }
}

/// 日期选择控制器（配合 `DatePicker` 使用）
///
/// 使用说明：
/// - 默认可选区间为「去年今天 ~ 今天+7 天」，可通过 [firstDate]/[lastDate] 覆盖；
/// - [initDate] 传毫秒时间戳时优先作为初始值；否则读取 [saveKey] 缓存，都没有则用当前时间；
/// - 若初始值早于 [firstDate]，会自动收敛到 [firstDate]；
/// - [onSelected] 在构造完成时触发一次，[onChanged] 在用户选择后触发；
/// - 提供 `getDateFormatYMD()` / `getDateFormatSapYMD()` 便于取格式化字符串。
///
/// 示例：
/// ```dart
/// final startPicker = DatePickerController(
///   PickerType.startDate,
///   saveKey: 'query_start_date',
///   lastDate: DateTime.now(),
/// );
/// ```
class DatePickerController extends PickerController {
  /// 当前选中的日期（响应式）
  Rx<DateTime> pickDate = DateTime.now().obs;

  /// 是否可用
  var enable = true.obs;

  /// 本地持久化 key（毫秒时间戳）
  final String? saveKey;

  /// 最小可选日期，默认一年前
  DateTime firstDate = DateTime(
      DateTime.now().year - 1, DateTime.now().month, DateTime.now().day);

  /// 最大可选日期，默认今天 +7 天
  DateTime lastDate = DateTime(
      DateTime.now().year, DateTime.now().month, DateTime.now().day + 7);

  /// 自定义按钮文字
  final String? buttonName;

  /// 初始日期（毫秒时间戳），为 0 时读取缓存
  int initDate;

  /// 用户选择后的回调
  Function(DateTime)? onChanged;

  /// 初始化完成时的回调
  Function(DateTime)? onSelected;

  /// 创建日期选择控制器
  ///
  /// [pickerType] 一般为 `PickerType.date/startDate/endDate`；其余参数见各字段说明。
  DatePickerController(
    super.pickerType, {
    this.saveKey,
    DateTime? firstDate,
    DateTime? lastDate,
    this.buttonName,
    this.onChanged,
    this.onSelected,
    this.initDate = 0,
  }) {
    var save = initDate > 0
        ? DateTime.fromMillisecondsSinceEpoch(initDate)
        : getSave();
    if (firstDate != null) this.firstDate = firstDate;
    if (lastDate != null) this.lastDate = lastDate;

    if (this.firstDate.isAfter(save)) {
      pickDate.value = this.firstDate;
    } else {
      pickDate.value = save;
    }
    onSelected?.call(pickDate.value);
  }

  void select(DateTime date) {
    pickDate.value = date;
    if (saveKey != null && saveKey!.isNotEmpty) {
      spSave(saveKey!, date.millisecondsSinceEpoch);
    }
    onSelected?.call(date);
    onChanged?.call(date);
  }

  DateTime getSave() {
    DateTime time = pickDate.value;
    if (saveKey != null && saveKey!.isNotEmpty) {
      int? save = spGet(saveKey!);
      if (save != null) {
        time = DateTime.fromMillisecondsSinceEpoch(save);
      }
    }
    return time;
  }

  DateTime getDate() {
    return pickDate.value;
  }

  String getDateFormatYMD() {
    return getDateYMD(time: pickDate.value);
  }

  String getDateFormatSapYMD() {
    return getDateSapYMD(time: pickDate.value);
  }
}

/// 多选选择器控制器（配合 `CheckBoxPicker` 使用）
///
/// 使用说明：
/// - 候选项需为 `PickerMesMoldingPackArea`（内部带可变 `isChecked` 标记）；
/// - [selectedIds] 保存已选项编号列表，[selectedText] 用于按钮上展示已选名称（空格拼接）；
/// - [saveKey] 非空时按编号列表持久化；首次加载无缓存时会默认勾选第一项；
/// - 支持全选/取消全选（[refreshCheckedList]）与单项勾选（[refreshCheckedItem]）；
/// - 注意：`select()` 在未勾选任何项时会因截取字符串抛异常，调用前请保证至少一项被选中。
///
/// 示例：
/// ```dart
/// final packAreaPicker = CheckBoxPickerController(
///   PickerType.mesMoldingPackAreaReportType,
///   saveKey: 'pack_area',
/// );
/// ```
class CheckBoxPickerController extends PickerController {
  /// 是否全选（响应式，驱动全选按钮状态）
  var isSelectAll = false.obs;

  /// 已选项名称拼接文本（响应式，展示在按钮上）
  var selectedText = 'CheckBox'.obs;

  /// 已选项编号列表
  var selectedIds = <String>[];

  /// 加载提示/错误文案
  var loadingError = ''.obs;

  /// 是否可用
  var enable = true.obs;

  /// 全量候选数据
  var checkboxData = <PickerItem>[];

  /// 当前展示（过滤后）的候选数据
  var checkboxItems = <PickerItem>[].obs;

  /// 本地持久化 key
  final String? saveKey;

  /// 自定义按钮文字
  final String? buttonName;

  /// 自定义取数逻辑
  final Future? dataList;

  /// 用户确认后的回调，参数为已选编号列表
  final Function(List<String>)? onChanged;

  /// 初始化/回选完成回调，参数为已选编号列表
  final Function(List<String>)? onSelected;

  /// 创建多选控制器
  ///
  /// [pickerType] 数据源类型；其余参数见各字段说明。
  CheckBoxPickerController(
    super.pickerType, {
    this.saveKey,
    this.buttonName,
    this.dataList,
    this.onChanged,
    this.onSelected,
  });

  void select() {
    var list = checkboxItems
        .where((v) => (v as PickerMesMoldingPackArea).isChecked)
        .toList();
    var text = '';
    selectedIds.clear();
    for (var s in list) {
      text += '${s.pickerName()}  ';
      selectedIds.add(s.pickerId());
    }
    selectedText.value = text.substring(0, text.length - 1);
    if (saveKey != null && saveKey!.isNotEmpty) {
      spSave(saveKey!, selectedIds);
    }
    onSelected?.call(selectedIds);
    onChanged?.call(selectedIds);
  }

  void search(String text) {
    if (text.trim().isEmpty) {
      checkboxItems.value = checkboxData;
    } else {
      checkboxItems.value = checkboxData
          .where(
            (v) => v.toShow().toUpperCase().contains(text.toUpperCase()),
          )
          .toList();
    }
    refreshCheckedAll();
  }

  void refreshCheckedAll() {
    isSelectAll.value =
        checkboxItems.every((v) => (v as PickerMesMoldingPackArea).isChecked);
  }

  void refreshCheckedList(bool checked) {
    isSelectAll.value = checked;
    for (var v in checkboxItems) {
      (v as PickerMesMoldingPackArea).isChecked = checked;
    }
    checkboxItems.refresh();
  }

  void refreshCheckedItem(int index, bool checked) {
    (checkboxItems[index] as PickerMesMoldingPackArea).isChecked = checked;
    checkboxItems.refresh();
    refreshCheckedAll();
  }

  List<PickerItem> getSave() {
    var list = <PickerItem>[];
    if (saveKey != null && saveKey!.isNotEmpty) {
      List<String> save = spGet(saveKey!) ?? <String>[];
      for (var s in save) {
        var item = checkboxData.firstWhereOrNull((e) => e.pickerId() == s);
        if (item != null) {
          list.add(item);
        }
      }
    }
    return list;
  }

  void initSelectState() {
    for (var s in checkboxItems) {
      (s as PickerMesMoldingPackArea).isChecked = false;
    }
    for (var s in getSave()) {
      (checkboxItems.firstWhere((v) => v.pickerId() == s.pickerId())
              as PickerMesMoldingPackArea)
          .isChecked = true;
    }
    checkboxItems.refresh();
    refreshCheckedAll();
  }

  void getData() {
    if (checkboxItems.isEmpty) {
      loadingError.value = 'picker_loading'.tr;
      Future fun = dataList ?? getDataList();
      fun.then((value) {
        if (value is List<PickerItem>) {
          loadingError.value = '';
          checkboxData = value;
          checkboxItems.value = value;
          if (value.length > 1) {
            var save = getSave();
            if (save.isEmpty) {
              (checkboxItems[0] as PickerMesMoldingPackArea).isChecked = true;
              save.add(checkboxItems[0]);
            }
            var text = '';
            selectedIds.clear();
            for (var s in save) {
              text += '${s.pickerName()}  ';
              selectedIds.add(s.pickerId());
              (checkboxItems.firstWhere((v) => v.pickerId() == s.pickerId())
                      as PickerMesMoldingPackArea)
                  .isChecked = true;
            }
            selectedText.value = text.substring(0, text.length - 1);
            onSelected?.call(selectedIds);
          }
        } else {
          loadingError.value = value as String;
        }
      });
    } else {
      initSelectState();
    }
  }
}
