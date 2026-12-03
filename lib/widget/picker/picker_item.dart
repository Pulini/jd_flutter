import 'package:get/get.dart';
import 'package:jd_flutter/utils/extension_util.dart';
/// 选择器数据项基类（配合 `OptionsPicker` / `LinkOptionsPicker` 使用）
///
/// 使用说明：
/// - 业务数据只需包成该基类的子类，并实现三个方法即可接入选择器：
///   [pickerId] 返回提交用的编号、[pickerName] 返回展示/筛选用的名称、[toShow] 返回展示文本；
/// - `toString()` 已被重写为 [toShow]，因此可直接放进 `Text(item)`；
/// - 子类一般同时提供 `fromJson` 命名构造，便于用 `JsonParse.list(...)` 批量解析；
/// - 需要二级联动时改用 [LinkPickerItem]。
abstract class PickerItem {
  /// 选择项名称（用于展示与搜索过滤）
  String pickerName();

  /// 选择项编号（用于提交给接口）
  String pickerId();

  /// 列表/选中后展示的完整文本
  String toShow();

  @override
  String toString() {
    return toShow();
  }
}

/// 二级联动选择器数据项基类
///
/// 使用说明：除实现 [PickerItem] 的三个方法外，还需实现 [subList] 返回其子项列表，
/// 供 `LinkOptionsPicker` 在选中主项后展示右侧子项。
abstract class LinkPickerItem extends PickerItem {
  /// 当前项下的子项列表（如工厂下的仓库列表）
  List<PickerItem> subList();
}

/// SAP 供应商选择项：显示 `(供应商编号)-名称`，[pickerId] 返回供应商编号。
class PickerSapSupplier extends PickerItem {
  PickerSapSupplier({
    required this.name,
    required this.supplierNumber,
  });

  PickerSapSupplier.fromJson(dynamic json) {
    name = JsonParse.str(json['Name']);
    supplierNumber = JsonParse.str(json['SAPSupplierNumber']);
  }

  String? name;
  String? supplierNumber;

  @override
  String pickerId() {
    return supplierNumber ?? '';
  }

  @override
  String pickerName() {
    return name?.trim() ?? '';
  }

  @override
  String toShow() {
    return '($supplierNumber)-$name';
  }
}

/// SAP 厂区选择项（字段 `FactoryArea`），编号与名称均为厂区名称。
class PickerSapCompany extends PickerItem {
  PickerSapCompany({
    required this.company,
  });

  PickerSapCompany.fromJson(dynamic json) {
    company = JsonParse.str(json['FactoryArea']);
  }

  String? company;

  @override
  String pickerId() {
    return company ?? '';
  }

  @override
  String pickerName() {
    return company ?? '';
  }

  @override
  String toShow() {
    return company ?? '';
  }
}

/// SAP 工厂选择项（`Name` + `SAPNumber`），[pickerId] 返回 SAP 编号。
class PickerSapFactory extends PickerItem {
  PickerSapFactory({
    required this.name,
    required this.number,
  });

  PickerSapFactory.fromJson(dynamic json) {
    name = JsonParse.str(json['Name']);
    number = JsonParse.toInt(json['SAPNumber']);
  }

  String? name;
  int? number;

  @override
  String pickerId() {
    return number == null || number == 0 ? '' : number.toString();
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return name ?? '';
  }
}

/// SAP 工作中心选择项（`Name` + `SAPNumber`）。
class PickerSapWorkCenter extends PickerItem {
  PickerSapWorkCenter({
    required this.name,
    required this.number,
  });

  PickerSapWorkCenter.fromJson(dynamic json) {
    name = JsonParse.str(json['Name']);
    number = JsonParse.str(json['SAPNumber']);
  }

  String? name;
  String? number;

  @override
  String pickerId() {
    return number ?? '';
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return '($number)-$name';
  }
}

/// SAP 部门选择项（`Name`、`DepartmentID`、`SAPNumber`）。
class PickerSapDepartment extends PickerItem {
  PickerSapDepartment({
    required this.name,
    required this.departmentId,
    required this.number,
  });

  PickerSapDepartment.fromJson(dynamic json) {
    name = JsonParse.str(json['Name']);
    departmentId = JsonParse.toInt(json['DepartmentID']);
    number = JsonParse.str(json['SAPNumber']);
  }

  String? name;
  int? departmentId;
  String? number;

  @override
  String pickerId() {
    return number ?? '';
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return '($number)-$name';
  }
}

/// MES 车间选择项（`Name`、`Number`、`ProcessFlowID`）。
class PickerMesWorkShop extends PickerItem {
  PickerMesWorkShop({
    required this.name,
    required this.number,
    required this.processFlowId,
  });

  PickerMesWorkShop.fromJson(dynamic json) {
    name = JsonParse.str(json['Name']);
    number = JsonParse.str(json['Number']);
    processFlowId = JsonParse.toInt(json['ProcessFlowID']);
  }

  String? name;
  String? number;
  int? processFlowId;

  @override
  String pickerId() {
    return number ?? '';
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return '($number)-$name';
  }
}

/// MES 部门选择项（`Name`、`DepartmentID`、`SAPNumber`）。
class PickerMesDepartment extends PickerItem {
  PickerMesDepartment({
    required this.name,
    required this.number,
    required this.departmentId,
  });

  PickerMesDepartment.fromJson(dynamic json) {
    name = JsonParse.str(json['Name']);
    departmentId = JsonParse.toInt(json['DepartmentID']);
    number = JsonParse.str(json['SAPNumber']);
  }

  String? name;
  String? number;
  int? departmentId;

  @override
  String pickerId() {
    return (departmentId ?? 0).toString();
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return '($number)-$name';
  }
}

/// MES 组织选择项（`ItemID`、`Code`、`Name`、`Number`、`AdminOrganizeID`）。
class PickerMesOrganization extends PickerItem {
  PickerMesOrganization({
    required this.itemId,
    required this.code,
    required this.name,
    required this.number,
    required this.adminOrganizeId,
  });

  PickerMesOrganization.fromJson(dynamic json) {
    itemId = JsonParse.toInt(json['ItemID']);
    code = JsonParse.str(json['Code']);
    name = JsonParse.str(json['Name']);
    number = JsonParse.str(json['Number']);
    adminOrganizeId = JsonParse.toInt(json['AdminOrganizeID']);
  }

  String? name;
  String? number;
  int? adminOrganizeId;
  int? itemId;
  String? code;

  @override
  String pickerId() {
    return itemId.toString();
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return '($number)-$name';
  }
}

/// SAP 工艺路线选择项（`Name` + `SAPNumber`）。
class PickerSapProcessFlow extends PickerItem {
  PickerSapProcessFlow({
    required this.name,
    required this.number,
  });

  PickerSapProcessFlow.fromJson(dynamic json) {
    name = JsonParse.str(json['Name']);
    number = JsonParse.str(json['SAPNumber']);
  }

  String? name;
  String? number;

  @override
  String pickerId() {
    return number ?? '';
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return '($number)-$name';
  }
}

/// MES 工艺路线选择项（`ProcessFlowName` + `ProcessFlowID`）。
class PickerMesProcessFlow extends PickerItem {
  PickerMesProcessFlow({
    required this.name,
    required this.processFlowId,
  });

  PickerMesProcessFlow.fromJson(dynamic json) {
    name = JsonParse.str(json['ProcessFlowName']);
    processFlowId = JsonParse.toInt(json['ProcessFlowID']);
  }

  String? name;
  int? processFlowId;

  @override
  String pickerId() {
    return (processFlowId ?? 0).toString();
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return name ?? '';
  }
}

/// SAP 机台选择项（`FNumber`、`FName`、`SAPNumber`、成本中心、所属部门）。
class PickerSapMachine extends PickerItem {
  PickerSapMachine({
    required this.id,
    required this.number,
    required this.name,
    required this.sapNumber,
    required this.sapCostCenterNumber,
    required this.deptID,
  });

  PickerSapMachine.fromJson(dynamic json) {
    id = JsonParse.toInt(json['ID']);
    number = JsonParse.str(json['FNumber']);
    name = JsonParse.str(json['FName']);
    sapNumber = JsonParse.str(json['SAPNumber']);
    sapCostCenterNumber = JsonParse.str(json['FSAPCostCenterNumber']);
    deptID = JsonParse.toInt(json['DeptID']);
  }

  int? id;
  String? number;
  String? name;
  String? sapNumber;
  String? sapCostCenterNumber;
  int? deptID;

  @override
  String pickerId() {
    return id.toString();
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return '($number)-$name';
  }
}

/// SAP 工作中心选择项（新版接口，额外带 `DepartmentID`）。
class PickerSapWorkCenterNew extends PickerItem {
  PickerSapWorkCenterNew({
    required this.name,
    required this.number,
    required this.departmentID,
  });

  PickerSapWorkCenterNew.fromJson(dynamic json) {
    name = JsonParse.str(json['Name']);
    number = JsonParse.str(json['SAPNumber']);
    departmentID = JsonParse.toInt(json['DepartmentID']);
  }

  String? name;
  String? number;
  int? departmentID;

  @override
  String pickerId() {
    return number ?? '';
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return '($number)-$name';
  }
}

/// SAP 分组选择项（`Name` + `ItemID`）。
class PickerSapGroup extends PickerItem {
  PickerSapGroup({
    required this.name,
    required this.itemId,
  });

  PickerSapGroup.fromJson(dynamic json) {
    name = JsonParse.str(json['Name']);
    itemId = JsonParse.toInt(json['ItemID']);
  }

  String? name;
  int? itemId;

  @override
  String pickerId() {
    return (itemId ?? 0).toString();
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return name ?? '';
  }
}

/// 工厂 + 仓库二级联动选择项：主项为工厂，`subList()` 返回其下仓库列表。
class PickerSapFactoryAndWarehouse extends LinkPickerItem {
  PickerSapFactoryAndWarehouse({
    required this.name,
    required this.number,
    required this.warehouseList,
  });

  PickerSapFactoryAndWarehouse.fromJson(dynamic json) {
    name = JsonParse.str(json['SapFactoryName']);
    number = JsonParse.str(json['SapFactoryNumber']);
    warehouseList = JsonParse.list(json['StockList'], PickerSapWarehouse.fromJson);
  }

  String? name;
  String? number;
  List<PickerSapWarehouse>? warehouseList;

  @override
  String pickerId() {
    return number ?? '';
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  List<PickerItem> subList() {
    return warehouseList ?? [];
  }

  @override
  String toShow() {
    return name??'';
  }
}

/// SAP 仓库选择项（`SAPStockName`、`SAPStockNumber`、`StockID`），常作为工厂二级子项。
class PickerSapWarehouse extends PickerItem {
  PickerSapWarehouse({
    required this.warehouseName,
    required this.warehouseNumber,
    required this.warehouseId,
  });

  PickerSapWarehouse.fromJson(dynamic json) {
    warehouseName = JsonParse.str(json['SAPStockName']);
    warehouseId = JsonParse.str(json['StockID']);
    warehouseNumber = JsonParse.str(json['SAPStockNumber']);
  }

  String? warehouseName;
  String? warehouseNumber;
  String? warehouseId;

  @override
  String pickerId() {
    return warehouseNumber ?? '';
  }

  @override
  String pickerName() {
    return warehouseName ?? '';
  }

  @override
  String toShow() {
    return '$warehouseName($warehouseNumber)';
  }
}

/// MES 报工类型选择项（`ItemID` + `ItemName`）。
class PickerMesProductionReportType extends PickerItem {
  PickerMesProductionReportType({
    required this.itemID,
    required this.itemName,
  });

  PickerMesProductionReportType.fromJson(dynamic json) {
    itemID = JsonParse.toInt(json['ItemID']);
    itemName = JsonParse.str(json['ItemName']);
  }

  int? itemID;
  String? itemName;

  @override
  String pickerId() {
    return (itemID ?? 0).toString();
  }

  @override
  String pickerName() {
    return itemName ?? '';
  }

  @override
  String toShow() {
    return itemName ?? '';
  }
}

/// MES 注塑包装区域选择项（`InterID` + `Name`）。
class PickerMesMoldingPackArea extends PickerItem {
  PickerMesMoldingPackArea({
    required this.id,
    required this.name,
  });

  PickerMesMoldingPackArea.fromJson(dynamic json) {
    id = JsonParse.toInt(json['InterID']);
    name = JsonParse.str(json['Name']);
  }

  int? id;
  String? name;
  bool isChecked = false;

  @override
  String pickerId() {
    return (id ?? 0).toString();
  }

  @override
  String pickerName() {
    return name?.trim() ?? '';
  }

  @override
  String toShow() {
    return name ?? '';
  }
}

/// SAP 库位选择项（`Location` + 未使用数量 `NoUsedNum`）。
class PickerSapWarehouseLocation extends PickerItem {
  PickerSapWarehouseLocation({
    required this.location,
    required this.noUsedNum,
  });

  PickerSapWarehouseLocation.fromJson(dynamic json) {
    location = JsonParse.str(json['Location']);
    noUsedNum = JsonParse.toDouble(json['NoUsedNum']);
  }

  String? location;
  double? noUsedNum;

  @override
  String pickerId() {
    return location ?? '';
  }

  @override
  String pickerName() {
    return 'widget_picker_location_remain'
        .trArgs([location ?? '', '${noUsedNum ?? ''}']);
  }

  @override
  String toShow() {
    return 'widget_picker_location_remain'
        .trArgs([location ?? '', '${noUsedNum ?? ''}']);
  }
}

/// MES 班组选择项（`DepartmentID`、`DepartmentNumber`、`DepartmentName`）。
class PickerMesGroup extends PickerItem {
  PickerMesGroup({
    required this.departmentID,
    required this.departmentNumber,
    required this.departmentName,
  });

  PickerMesGroup.fromJson(dynamic json) {
    departmentID = JsonParse.toInt(json['DepartmentID']);
    departmentNumber = JsonParse.str(json['DepartmentNumber']);
    departmentName = JsonParse.str(json['DepartmentName']);
  }

  int? departmentID;
  String? departmentNumber;
  String? departmentName;

  @override
  String pickerId() {
    return departmentID.toString();
  }

  @override
  String pickerName() {
    return departmentName ?? '';
  }

  @override
  String toShow() {
    return '($departmentNumber)-$departmentName';
  }
}

/// MES 库存二级联动选择项：主项为库存名称，`subList()` 返回 `stockList`。
class MesStockInfo extends LinkPickerItem {
  MesStockInfo({
    required this.itemID,
    required this.name,
    required this.stockList,
  });

  MesStockInfo.fromJson(dynamic json) {
    name = JsonParse.str(json['Name']);
    itemID = JsonParse.toInt(json['ItemID']);
    stockList = JsonParse.list(json['EntryList'], StockItem.fromJson);
  }

  int? itemID;
  String? name;
  List<StockItem>? stockList;

  @override
  String pickerId() {
    return (itemID ?? -1).toString();
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  List<PickerItem> subList() {
    return stockList ?? [];
  }

  @override
  String toShow() {
    return name ?? '';
  }
}

/// 库存明细选择项（`ItemID` + `Name`），作为 [MesStockInfo] 的子项。
class StockItem extends PickerItem {
  StockItem({
    required this.itemID,
    required this.name,
  });

  StockItem.fromJson(dynamic json) {
    itemID = JsonParse.toInt(json['ItemID']);
    name = JsonParse.str(json['Name']);
  }

  int? itemID;
  String? name;

  @override
  String pickerId() {
    return (itemID ?? -1).toString();
  }

  @override
  String pickerName() {
    return name ?? '';
  }

  @override
  String toShow() {
    return name ?? '';
  }
}

/// 订单库存选择项（`FactoryID`、`StockName`、`StockID`），按订单选择仓库时使用。
class OrderStockItem extends PickerItem {
  OrderStockItem({
    required this.factoryID,
    required this.stockName,
    required this.stockID,
  });

  OrderStockItem.fromJson(dynamic json) {
    factoryID = JsonParse.str(json['FactoryID']);
    stockName = JsonParse.str(json['StockName']);
    stockID = JsonParse.toInt(json['StockID']);
  }

  String? factoryID;
  String? stockName;
  int? stockID;

  @override
  String pickerId() {
    return (stockID ?? -1).toString();
  }

  @override
  String pickerName() {
    return stockName ?? '';
  }

  @override
  String toShow() {
    return stockName ?? '';
  }
}

/// SAP 收货目的地选择项（`ZADGE_RCVER` + `ZADGE_RCVER_TEXT`）。
class PickerSapDestination extends PickerItem {
  PickerSapDestination({
    required this.destinationId,
    required this.destinationName,
  });

  PickerSapDestination.fromJson(dynamic json) {
    destinationId = JsonParse.str(json['ZADGE_RCVER']);
    destinationName = JsonParse.str(json['ZADGE_RCVER_TEXT']);
  }

  String? destinationId;
  String? destinationName;

  @override
  String pickerId() {
    return destinationId??'';
  }

  @override
  String pickerName() {
    return destinationName ?? '';
  }

  @override
  String toShow() {
    return destinationName ?? '';
  }
}

/// SAP 产品/事业部选择项（`DOMVALUE_L` + `DDTEXT`）。
class PickerSapDivision extends PickerItem {
  PickerSapDivision({
    required this.divisionId,
    required this.divisionName,
  });

  PickerSapDivision.fromJson(dynamic json) {
    divisionId = JsonParse.str(json['DOMVALUE_L']);
    divisionName = JsonParse.str(json['DDTEXT']);
  }

  String? divisionId;
  String? divisionName;

  @override
  String pickerId() {
    return divisionId??'';
  }

  @override
  String pickerName() {
    return divisionName ?? '';
  }

  @override
  String toShow() {
    return divisionName ?? '';
  }
}
