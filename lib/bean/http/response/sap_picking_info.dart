import 'package:collection/collection.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/utils/extension_util.dart';

// {
//   "ZTYPE": "1",
//   "NOTICE_NO": "000000128279",
//   "DISPATCH_NO": "000000097386",
//   "ZVBELN_ORI": "",
//   "ZZGCXT": "",
//   "ZWOFNR": "",
//   "ZZPGJT": "BLZ",
//   "ERDAT": "2024-11-14",
//   "KTSCH": "BL",
//   "WERKS": "",
//   "LGORT": "1001",
//   "LGOBE": "金臻原材料仓",
//   "USNAM": "",
//   "EBELN": "",
//   "LIFNR": "",
//   "NAME1": ""
// }
class SapPickingInfo {
  SapPickingInfo({
    this.orderType,
    this.noticeNo,
    this.dispatchNumber,
    this.instructionNo,
    this.typeBody,
    this.pickingOrderNo,
    this.machineNumber,
    this.orderDate,
    this.process,
    this.factoryNO,
    this.location,
    this.warehouse,
    this.picker,
    this.purchaseOrder,
    this.supplierID,
    this.supplierName,
  });

  bool select = false;

  String? orderType; //ZTYPE 单据类型
  String? noticeNo; //NOTICE_NO 通知单号
  String? dispatchNumber; //DISPATCH_NO 派工单号
  String? instructionNo; //ZVBELN_ORI 指令号
  String? typeBody; //ZZGCXT 型体
  String? pickingOrderNo; //ZWOFNR 单据号
  String? machineNumber; //ZZPGJT 机台号
  String? orderDate; //ERDAT 派工日期
  String? process; //KTSCH 制程
  String? factoryNO; //WERKS 工厂编号
  String? location; //LGORT 库存位置
  String? warehouse; //LGOBE 库存名
  String? picker; //USNAM 领料员
  String? purchaseOrder; //EBELN 采购订单
  String? supplierID; //LIFNR 供应商编号
  String? supplierName; //NAME1 供应商名称

  SapPickingInfo.fromJson(dynamic json) {
    orderType = JsonParse.str(json['ZTYPE']);
    noticeNo = JsonParse.str(json['NOTICE_NO']);
    dispatchNumber = JsonParse.str(json['DISPATCH_NO']);
    instructionNo = JsonParse.str(json['ZVBELN_ORI']);
    typeBody = JsonParse.str(json['ZZGCXT']);
    pickingOrderNo = JsonParse.str(json['ZWOFNR']);
    machineNumber = JsonParse.str(json['ZZPGJT']);
    orderDate = JsonParse.str(json['ERDAT']);
    process = JsonParse.str(json['KTSCH']);
    factoryNO = JsonParse.str(json['WERKS']);
    location = JsonParse.str(json['LGORT']);
    warehouse = JsonParse.str(json['LGOBE']);
    picker = JsonParse.str(json['USNAM']);
    purchaseOrder = JsonParse.str(json['EBELN']);
    supplierID = JsonParse.str(json['LIFNR']);
    supplierName = JsonParse.str(json['NAME1']);
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['ZTYPE'] = orderType;
    map['NOTICE_NO'] = noticeNo;
    map['DISPATCH_NO'] = dispatchNumber;
    map['ZVBELN_ORI'] = instructionNo;
    map['ZZGCXT'] = typeBody;
    map['ZWOFNR'] = pickingOrderNo;
    map['ZZPGJT'] = machineNumber;
    map['ERDAT'] = orderDate;
    map['KTSCH'] = process;
    map['WERKS'] = factoryNO;
    map['LGORT'] = location;
    map['LGOBE'] = warehouse;
    map['USNAM'] = picker;
    map['EBELN'] = purchaseOrder;
    map['LIFNR'] = supplierID;
    map['NAME1'] = supplierName;
    return map;
  }

  String orderHint() {
    return dispatchNumber?.isEmpty == true
        ? 'sap_picking_supplement_order_no'.tr
        : 'sap_picking_dispatch_order_no'.tr;
  }

  String orderNumber() {
    return dispatchNumber?.isEmpty == true ? pickingOrderNo??'' : dispatchNumber??'';
  }
}

class SapPickingBarCodeInfo {
  SapPickingBarCodeInfo({
    this.barCode,
    this.materialNumber,
    this.materialName,
    this.qty,
    this.unitName,
  });

  bool scanned = false;
  String? barCode;
  String? materialNumber;
  String? materialName;
  double? qty;
  String? unitName;

  SapPickingBarCodeInfo.fromJson(dynamic json) {
    barCode = JsonParse.str(json['BarCode']);
    materialNumber = JsonParse.str(json['MaterialNumber']);
    materialName = JsonParse.str(json['MaterialName']);
    qty = JsonParse.toDouble(json['Qty']);
    unitName = JsonParse.str(json['UnitName']);
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['BarCode'] = barCode;
    map['MaterialNumber'] = materialNumber;
    map['MaterialName'] = materialName;
    map['Qty'] = qty;
    map['UnitName'] = unitName;
    return map;
  }
}

class SapPickingDetailInfo {
  SapPickingDetailInfo({
    this.order,
    this.labels,
    this.dispatch,
  });

  List<SapProductionPickingDetailOrderInfo>? order;
  List<SapPickingDetailLabelInfo>? labels;
  List<SapProductionPickingDetailDispatchInfo>? dispatch;

  SapPickingDetailInfo.fromJson(dynamic json) {
    order = JsonParse.list(json['ORDER'], SapProductionPickingDetailOrderInfo.fromJson);
    labels = JsonParse.list(json['PICK'], SapPickingDetailLabelInfo.fromJson);
    dispatch = JsonParse.list(json['DISPATCH'], SapProductionPickingDetailDispatchInfo.fromJson);
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['ORDER'] = order?.map((e) => e.toJson()).toList();
    map['PICK'] = labels?.map((e) => e.toJson()).toList();
    map['DISPATCH'] = dispatch?.map((e) => e.toJson()).toList();
    return map;
  }
}

//  {
//    "ZTYPE": "1",
//    "NOTICE_NO": "000000128279",
//    "NOTICE_ITEM": "00001",
//    "DISPATCH_NO": "000000097386",
//    "DISPATCH_ITEM": "00050",
//    "DISPATCH_DATE": "2024-11-14",
//    "AUFNR": "002011269235",
//    "ZZPGJT": "BLZ",
//    "WERKS": "1500",
//    "LGORT": "1001",
//    "LGOBE": "金臻原材料仓",
//    "KTSCH": "BL",
//    "ZZXTNO": "",
//    "SATNR": "460200181",
//    "MAKTX_S": "TPU-3698AYL-1",
//    "ZCM": "",
//    "MATNR": "460200181",
//    "MAKTX": "TPU-3698AYL-1",
//    "ZSFDL": "",
//    "BDMNG": 29.921,
//    "ENMNG": 0.0,
//    "LABST": 0.0,
//    "MEINS": "千克",
//    "AUSME": "",
//    "ZCOEFFICIENT": 0.0,
//    "ZVBELN_ORI": "",
//    "ZPOSNR_ORI": "000000",
//    "ITEM": [],
//    "EBELN": "",
//    "EBELP": "00000"
//  }

class SapProductionPickingDetailOrderInfo {
  SapProductionPickingDetailOrderInfo({
    this.orderType,
    this.noticeNo,
    this.noticeLineNo,
    this.dispatchNumber,
    this.dispatchLineNumber,
    this.dispatchDate,
    this.productionOrderNumber,
    this.machineNumber,
    this.factoryNumber,
    this.location,
    this.warehouse,
    this.process,
    this.typeBody,
    this.materialNumber,
    this.materialName,
    this.size,
    this.sizeMaterialNumber,
    this.sizeMaterialName,
    this.beyondFlag,
    this.demandQty,
    this.deliveryQty,
    this.lineStock,
    this.basicUnit,
    this.commonUnit,
    this.coefficient,
    this.instructionsNo,
    this.productionOrderItemNumber,
    this.recommend,
    this.purchaseOrder,
    this.purchaseOrderLine,
  });

  bool select = true;

  String? orderType; //单据类型  ZTYPE
  String? noticeNo; //通知单号  NOTICE_NO
  String? noticeLineNo; //通知单行  NOTICE_ITEM
  String? dispatchNumber; //派工单号  DISPATCH_NO
  String? dispatchLineNumber; //派工单行号  DISPATCH_ITEM
  String? dispatchDate; //派工日期  DISPATCH_DATE
  String? productionOrderNumber; //生产订单号  AUFNR
  String? machineNumber; //派工机台  ZZPGJT
  String? factoryNumber; //工厂编号  WERKS
  String? location; //库存位置  LGORT
  String? warehouse; //库存名  LGOBE
  String? process; //制程  KTSCH
  String? typeBody; //型体  ZZXTNO
  String? materialNumber; //物料编号  SATNR
  String? materialName; //物料描述  MAKTX_S
  String? size; //尺码  ZCM
  String? sizeMaterialNumber; //尺码物料编号  MATNR
  String? sizeMaterialName; //尺码物料描述  MAKTX
  String? beyondFlag; //多领  ZSFDL
  double? demandQty; //需求量  BDMNG
  double? deliveryQty; //已发货数量  ENMNG
  double? lineStock; //线边仓库存  LABST
  String? basicUnit; //基本单位  MEINS
  String? commonUnit; //常用单位  AUSME
  double? coefficient; //系数  ZCOEFFICIENT
  String? instructionsNo; //指令号  ZVBELN_ORI
  String? productionOrderItemNumber; //生产订单项目号  ZPOSNR_ORI
  List<RecommendedPositionInfo>? recommend; //推荐库位  ITEM
  String? purchaseOrder; //采购订单号  EBELN
  String? purchaseOrderLine; //代购订单行号  EBELP

  SapProductionPickingDetailOrderInfo.fromJson(dynamic json) {
    orderType = JsonParse.str(json['ZTYPE']);
    noticeNo = JsonParse.str(json['NOTICE_NO']);
    noticeLineNo = JsonParse.str(json['NOTICE_ITEM']);
    dispatchNumber = JsonParse.str(json['DISPATCH_NO']);
    dispatchLineNumber = JsonParse.str(json['DISPATCH_ITEM']);
    dispatchDate = JsonParse.str(json['DISPATCH_DATE']);
    productionOrderNumber = JsonParse.str(json['AUFNR']);
    machineNumber = JsonParse.str(json['ZZPGJT']);
    factoryNumber = JsonParse.str(json['WERKS']);
    location = JsonParse.str(json['LGORT']);
    warehouse = JsonParse.str(json['LGOBE']);
    process = JsonParse.str(json['KTSCH']);
    typeBody = JsonParse.str(json['ZZXTNO']);
    materialNumber = JsonParse.str(json['SATNR']);
    materialName = JsonParse.str(json['MAKTX_S']);
    size = JsonParse.str(json['ZCM']);
    sizeMaterialNumber = JsonParse.str(json['MATNR']);
    sizeMaterialName = JsonParse.str(json['MAKTX']);
    beyondFlag = JsonParse.str(json['ZSFDL']);
    demandQty = JsonParse.toDouble(json['BDMNG']);
    deliveryQty = JsonParse.toDouble(json['ENMNG']);
    lineStock = JsonParse.toDouble(json['LABST']);
    basicUnit = JsonParse.str(json['MEINS']);
    commonUnit = JsonParse.str(json['AUSME']);
    coefficient = JsonParse.toDouble(json['ZCOEFFICIENT']);
    instructionsNo = JsonParse.str(json['ZVBELN_ORI']);
    productionOrderItemNumber = JsonParse.str(json['ZPOSNR_ORI']);
    recommend = JsonParse.list(json['ITEM'], RecommendedPositionInfo.fromJson);
    purchaseOrder = JsonParse.str(json['EBELN']);
    purchaseOrderLine = JsonParse.str(json['EBELP']);
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['ZTYPE'] = orderType;
    map['NOTICE_NO'] = noticeNo;
    map['NOTICE_ITEM'] = noticeLineNo;
    map['DISPATCH_NO'] = dispatchNumber;
    map['DISPATCH_ITEM'] = dispatchLineNumber;
    map['DISPATCH_DATE'] = dispatchDate;
    map['AUFNR'] = productionOrderNumber;
    map['ZZPGJT'] = machineNumber;
    map['WERKS'] = factoryNumber;
    map['LGORT'] = location;
    map['LGOBE'] = warehouse;
    map['KTSCH'] = process;
    map['ZZXTNO'] = typeBody;
    map['SATNR'] = materialNumber;
    map['MAKTX_S'] = materialName;
    map['ZCM'] = size;
    map['MATNR'] = sizeMaterialNumber;
    map['MAKTX'] = sizeMaterialName;
    map['ZSFDL'] = beyondFlag;
    map['BDMNG'] = demandQty;
    map['ENMNG'] = deliveryQty;
    map['LABST'] = lineStock;
    map['MEINS'] = basicUnit;
    map['AUSME'] = commonUnit;
    map['ZCOEFFICIENT'] = coefficient;
    map['ZVBELN_ORI'] = instructionsNo;
    map['ZPOSNR_ORI'] = productionOrderItemNumber;
    if (recommend != null) {
      map['ITEM'] = recommend?.map((v) => v.toJson()).toList();
    }
    map['EBELN'] = purchaseOrder;
    map['EBELP'] = purchaseOrderLine;
    return map;
  }

  double getRemainder() => demandQty.sub(deliveryQty ?? 0);
}

class RecommendedPositionInfo {
  RecommendedPositionInfo({
    this.warehouse,
    this.warehouseLocation,
    this.palletNo,
    this.qty,
  });

  RecommendedPositionInfo.fromJson(dynamic json) {
    warehouse = JsonParse.str(json['ZWH']);
    warehouseLocation = JsonParse.str(json['ZLOCAL']);
    palletNo = JsonParse.str(json['ZFTRAYNO']);
    qty = JsonParse.str(json['ZBASEQTY']);
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['ZWH'] = warehouse;
    map['ZLOCAL'] = warehouseLocation;
    map['ZFTRAYNO'] = palletNo;
    map['ZBASEQTY'] = qty;
    return map;
  }

  String? warehouse; //仓库  ZWH
  String? warehouseLocation; //库位  ZLOCAL
  String? palletNo; //托盘号  ZFTRAYNO
  String? qty; //数量  ZBASEQTY
}

class SapProductionPickingDetailDispatchInfo {
  SapProductionPickingDetailDispatchInfo({
    this.instructionNo,
    this.orderNumber,
    this.dispatchLineNumber,
    this.dispatchDate,
    this.productionOrderNo,
    this.machineNumber,
    this.purchaseOrderNumber,
    this.purchaseOrderLineNumber,
  });

  String? instructionNo; //指令号 ZVBELN_ORI
  String? orderNumber; //派工单号  DISPATCH_NO
  String? dispatchLineNumber; //派工单行号  DISPATCH_ITEM
  String? dispatchDate; //派工日期 DISPATCH_DATE
  String? productionOrderNo; //生产订单号 AUFNR
  String? machineNumber; //机台号 ZZPGJT
  String? purchaseOrderNumber; //合同编号  EBELN
  String? purchaseOrderLineNumber; //合同行号  EBELP

  SapProductionPickingDetailDispatchInfo.fromJson(dynamic json) {
    instructionNo = JsonParse.str(json['ZVBELN_ORI']);
    orderNumber = JsonParse.str(json['DISPATCH_NO']);
    dispatchLineNumber = JsonParse.str(json['DISPATCH_ITEM']);
    dispatchDate = JsonParse.str(json['DISPATCH_DATE']);
    productionOrderNo = JsonParse.str(json['AUFNR']);
    machineNumber = JsonParse.str(json['ZZPGJT']);
    purchaseOrderNumber = JsonParse.str(json['EBELN']);
    purchaseOrderLineNumber = JsonParse.str(json['EBELP']);
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['ZVBELN_ORI'] = instructionNo;
    map['DISPATCH_NO'] = orderNumber;
    map['DISPATCH_ITEM'] = dispatchLineNumber;
    map['DISPATCH_DATE'] = dispatchDate;
    map['AUFNR'] = productionOrderNo;
    map['ZZPGJT'] = machineNumber;
    map['EBELN'] = purchaseOrderNumber;
    map['EBELP'] = purchaseOrderLineNumber;
    return map;
  }
}

class SapPickingDetailLabelInfo {
  SapPickingDetailLabelInfo({
    this.pickingType,
    this.unit,
    this.quantity,
    this.size,
    this.typeBody,
    this.instructionsNo,
    this.salesOrderLineItem,
    this.salesOrderNo,
    this.batchNumber,
    this.materialCode,
    this.materialName,
    this.sizeMaterialCode,
    this.warehouseLocation,
    this.location,
    this.labelCode,
    this.palletNumber,
  });

  List<DistributableInfo> distribution = []; //分配数据

  String? factory; //WERKS  工厂
  String? palletNumber; //ZFTRAYNO 托盘号
  String? labelCode; //BQID  贴标号
  String? location; //LGORT 存储位置
  String? warehouseLocation; //ZLOCAL  库位
  String? sizeMaterialCode; //MATNR 尺码物料编号
  String? materialName; //MAKTX_S 一般物料描述
  String? materialCode; //SATNR 一般物料编号
  String? batchNumber; //CHARG  批号
  String? salesOrderNo; //KDAUF 销售订单号
  String? salesOrderLineItem; //KDPOS 销售订单行项
  String? instructionsNo; //ZZVBELN 指令
  String? typeBody; //ZZXTNO 型体
  String? size; //SIZE1 尺码
  double? quantity; //MENGE 数量
  String? unit; //MEINS 单位
  String? pickingType; //ZBQLY  领料类型 B0、整箱领料 B1、拆箱领料 B2、不领料

  SapPickingDetailLabelInfo.fromJson(dynamic json) {
    factory = JsonParse.str(json['WERKS']);
    palletNumber = JsonParse.str(json['ZFTRAYNO']);
    labelCode = JsonParse.str(json['BQID']);
    location = JsonParse.str(json['LGORT']);
    warehouseLocation = JsonParse.str(json['ZLOCAL']);
    sizeMaterialCode = JsonParse.str(json['MATNR']);
    materialName = JsonParse.str(json['MAKTX_S']);
    materialCode = JsonParse.str(json['SATNR']);
    batchNumber = JsonParse.str(json['CHARG']);
    salesOrderNo = JsonParse.str(json['KDAUF']);
    salesOrderLineItem = JsonParse.str(json['KDPOS']);
    instructionsNo = JsonParse.str(json['ZZVBELN']);
    typeBody = JsonParse.str(json['ZZXTNO']);
    size = JsonParse.str(json['SIZE1']);
    quantity = JsonParse.toDouble(json['MENGE']);
    unit = JsonParse.str(json['MEINS']);
    pickingType = JsonParse.str(json['ZBQLY']);
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['WERKS'] = factory;
    map['ZFTRAYNO'] = palletNumber;
    map['BQID'] = labelCode;
    map['LGORT'] = location;
    map['ZLOCAL'] = warehouseLocation;
    map['MATNR'] = sizeMaterialCode;
    map['MAKTX_S'] = materialName;
    map['SATNR'] = materialCode;
    map['CHARG'] = batchNumber;
    map['KDAUF'] = salesOrderNo;
    map['KDPOS'] = salesOrderLineItem;
    map['ZZVBELN'] = instructionsNo;
    map['ZZXTNO'] = typeBody;
    map['SIZE1'] = size;
    map['MENGE'] = quantity;
    map['MEINS'] = unit;
    map['ZBQLY'] = pickingType;
    return map;
  }

  double getPickQty() => distribution.isEmpty
      ? 0
      : distribution.map((v) => v.qty).reduce((a, b) => a.add(b));
}

class PalletDetailInfo {
  List<PalletDetailItem1Info>? item1;
  List<PalletDetailItem2Info>? item2;

  PalletDetailInfo({this.item1, this.item2});

  PalletDetailInfo.fromJson(dynamic json) {
      item1 = [
        if (json['ITEM'] != null)
          for (var v in json['ITEM'])
            PalletDetailItem1Info.fromJson(v)
      ];
      item2 = [
        if (json['ITEM2'] != null)
          for (var v in json['ITEM2'])
            PalletDetailItem2Info.fromJson(v)
      ];
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (item1 != null) {
      map['ITEM'] = item1?.map((v) => v.toJson()).toList();
    }
    if (item2 != null) {
      map['ITEM2'] = item2?.map((v) => v.toJson()).toList();
    }
    return map;
  }
}

class PalletDetailItem1Info {
  RxBool select=false.obs;

  String? factoryNumber; //工厂  WERKS
  String? factoryName; //工厂  NAME1_WRK
  String? warehouseNumber; //仓库  LGORT
  String? warehouseName; //仓库名 LGOBE
  String? location; //库位 ZLOCAL
  String? palletNumber; //托盘号  ZFTRAYNO
  String? labelNumber; //标签ID  BQID
  String? materialNumber; //一般物料编码 SATNR
  String? materialName; //一般物料名称 MAKTX1
  String? sizeMaterialNumber; //尺码物料编码 MATNR
  String? sizeMaterialName; //尺码物料名称 MAKTX
  String? typeBody; //型体 ZZXTNO
  String? size; //尺码 SIZE1
  String? instructionNo; //指令号 ZVBELN_ORI
  String? salesOrderNo; //销售订单号  KDAUF
  int? salesOrderLineItem; //销售订单行项目  KDPOS
  String? batch; //批次  CHARG
  double? quantity; //数量 MENGE
  String? unit; //单位 MEINS
  String? customsDeclarationType;//ZCUSDECLARATYPE 报关形式
  String? orderType;//ZISBD 单据类型

  PalletDetailItem1Info({
    this.factoryNumber,
    this.factoryName,
    this.warehouseNumber,
    this.warehouseName,
    this.location,
    this.palletNumber,
    this.labelNumber,
    this.materialNumber,
    this.materialName,
    this.sizeMaterialNumber,
    this.sizeMaterialName,
    this.typeBody,
    this.size,
    this.instructionNo,
    this.salesOrderNo,
    this.salesOrderLineItem,
    this.batch,
    this.quantity,
    this.unit,
    this.customsDeclarationType,
  });

  PalletDetailItem1Info.fromJson(dynamic json) {
    factoryNumber = JsonParse.str(json['WERKS']);
    factoryName = JsonParse.str(json['NAME1_WRK']);
    warehouseNumber = JsonParse.str(json['LGORT']);
    warehouseName = JsonParse.str(json['LGOBE']);
    location = JsonParse.str(json['ZLOCAL']);
    palletNumber = JsonParse.str(json['ZFTRAYNO']);
    labelNumber = JsonParse.str(json['BQID']);
    materialNumber = JsonParse.str(json['SATNR']);
    materialName = JsonParse.str(json['MAKTX1']);
    sizeMaterialNumber = JsonParse.str(json['MATNR']);
    sizeMaterialName = JsonParse.str(json['MAKTX']);
    typeBody = JsonParse.str(json['ZZXTNO']);
    size = JsonParse.str(json['SIZE1']);
    instructionNo = JsonParse.str(json['ZVBELN_ORI']);
    salesOrderNo = JsonParse.str(json['KDAUF']);
    salesOrderLineItem = JsonParse.toInt(json['KDPOS']);
    batch = JsonParse.str(json['CHARG']);
    quantity = JsonParse.toDouble(json['MENGE']);
    unit = JsonParse.str(json['MEINS']);
    customsDeclarationType = JsonParse.str(json['ZCUSDECLARATYPE']);
    orderType = JsonParse.str(json['ZISBD']);
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['WERKS'] = factoryNumber;
    map['NAME1_WRK'] = factoryName;
    map['LGORT'] = warehouseNumber;
    map['LGOBE'] = warehouseName;
    map['ZLOCAL'] = location;
    map['ZFTRAYNO'] = palletNumber;
    map['BQID'] = labelNumber;
    map['SATNR'] = materialNumber;
    map['MAKTX1'] = materialName;
    map['MAKTX'] = sizeMaterialName;
    map['MATNR'] = sizeMaterialNumber;
    map['ZZXTNO'] = typeBody;
    map['SIZE1'] = size;
    map['ZVBELN_ORI'] = instructionNo;
    map['KDAUF'] = salesOrderNo;
    map['KDPOS'] = salesOrderLineItem;
    map['CHARG'] = batch;
    map['MENGE'] = quantity;
    map['MEINS'] = unit;
    map['ZCUSDECLARATYPE'] = customsDeclarationType;
    map['ZISBD'] = orderType;
    return map;
  }
}

class PalletDetailItem2Info {
  String? factoryNumber; //工厂  WERKS
  String? warehouseNumber; //仓库  LGORT
  String? location; //库位 ZLOCAL
  String? palletNumber; //托盘号  ZFTRAYNO
  String? factoryName; //NAME1_WRK  工厂名称
  String? palletExistence; //托盘是否存在  空 托盘不存在、 X 托盘存在 ZTRAY_CFMRT1
  String? palletState; //托盘状态  空 托盘无货、 X 当前条件下有货、Y 托盘有货但不在当前查询条件下  ZTRAY_CFMRT2

  PalletDetailItem2Info({
    this.factoryNumber,
    this.warehouseNumber,
    this.location,
    this.palletNumber,
    this.factoryName,
    this.palletExistence,
    this.palletState,
  });

  PalletDetailItem2Info.fromJson(dynamic json) {
    factoryNumber = JsonParse.str(json['WERKS']);
    warehouseNumber = JsonParse.str(json['LGORT']);
    location = JsonParse.str(json['ZLOCAL']);
    palletNumber = JsonParse.str(json['ZFTRAYNO']);
    factoryName = JsonParse.str(json['NAME1_WRK']);
    palletExistence = JsonParse.str(json['ZTRAY_CFMRT1']);
    palletState = JsonParse.str(json['ZTRAY_CFMRT2']);
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['WERKS'] = factoryNumber;
    map['LGORT'] = warehouseNumber;
    map['ZLOCAL'] = location;
    map['ZFTRAYNO'] = palletNumber;
    map['NAME1_WRK'] = factoryName;
    map['ZTRAY_CFMRT1'] = palletExistence;
    map['ZTRAY_CFMRT2'] = palletState;
    return map;
  }
}

class SapPalletDetailInfo {
  SapPalletDetailInfo({
    this.unit,
    this.quantity,
    this.size,
    this.typeBody,
    this.instructionsNo,
    this.salesOrderLineItem,
    this.salesOrderNo,
    this.batchNumber,
    this.sizeMaterialCode,
    this.sizeMaterialName,
    this.warehouseLocation,
    this.location,
    this.labelNumber,
    this.palletNumber,
  });

  double pickQty=0.0;
  RxBool isSelect=false.obs;

  String? factory; //WERKS  工厂
  String? factoryName; //NAME1_WRK  工厂名称
  String? orderType;//ZISBD 单据类型
  String? customsDeclarationType;//ZCUSDECLARATYPE 报关形式
  String? palletNumber; //ZFTRAYNO 托盘号
  String? labelNumber; //BQID  贴标号
  String? outBoxLabelNumber; //ZDBBQID  外箱贴标号
  String? location; //LGORT 存储位置
  String? warehouseLocation; //ZLOCAL  库位
  String? materialCode; //SATNR 一般物料编号
  String? sizeMaterialCode; //MATNR 尺码物料编号
  String? sizeMaterialName; //MAKTX 尺码物料描述
  String? batchNumber; //CHARG  批号
  String? salesOrderNo; //KDAUF 销售订单号
  int? salesOrderLineItem; //KDPOS 销售订单行项
  String? instructionsNo; //ZZVBELN 指令
  String? typeBody; //ZZXTNO 型体
  String? size; //SIZE1 尺码
  double? quantity; //MENGE 数量
  String? unit; //MEINS 单位
  String? pieceNo; //ZPIECE_NO 件号
  String? outBoxLabelPieceNo; //ZPIECE_NO_DB 外箱标件号
  String? supplierName; //NAME1_LIF 供应商

  SapPalletDetailInfo.fromJson(dynamic json) {
    factory = JsonParse.str(json['WERKS']);
    factoryName = JsonParse.str(json['NAME1_WRK']);
    orderType = JsonParse.str(json['ZISBD']);
    customsDeclarationType = JsonParse.str(json['ZCUSDECLARATYPE']);
    palletNumber = JsonParse.str(json['ZFTRAYNO']);
    labelNumber = JsonParse.str(json['BQID']);
    outBoxLabelNumber = JsonParse.str(json['ZDBBQID']);
    location = JsonParse.str(json['LGORT']);
    warehouseLocation = JsonParse.str(json['ZLOCAL']);
    sizeMaterialCode = JsonParse.str(json['MATNR']);
    materialCode = JsonParse.str(json['SATNR']);
    sizeMaterialName = JsonParse.str(json['MAKTX']);
    batchNumber = JsonParse.str(json['CHARG']);
    salesOrderNo = JsonParse.str(json['KDAUF']);
    salesOrderLineItem = JsonParse.toInt(json['KDPOS']);
    instructionsNo = JsonParse.str(json['ZZVBELN']);
    typeBody = JsonParse.str(json['ZZXTNO']);
    size = JsonParse.str(json['SIZE1']);
    quantity = JsonParse.toDouble(json['MENGE']);
    unit = JsonParse.str(json['MEINS']);
    pieceNo = JsonParse.str(json['ZPIECE_NO']);
    outBoxLabelPieceNo = JsonParse.str(json['ZPIECE_NO_DB']);
    supplierName = JsonParse.str(json['NAME1_LIF']);
    pickQty=quantity??0;
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['WERKS'] = factory;
    map['NAME1_WRK'] = factoryName;
    map['ZISBD'] = orderType;
    map['ZCUSDECLARATYPE'] = customsDeclarationType;
    map['ZFTRAYNO'] = palletNumber;
    map['ZDBBQID'] = outBoxLabelNumber;
    map['BQID'] = labelNumber;
    map['LGORT'] = location;
    map['ZLOCAL'] = warehouseLocation;
    map['SATNR'] = materialCode;
    map['MATNR'] = sizeMaterialCode;
    map['MAKTX'] = sizeMaterialName;
    map['CHARG'] = batchNumber;
    map['KDAUF'] = salesOrderNo;
    map['KDPOS'] = salesOrderLineItem;
    map['ZZVBELN'] = instructionsNo;
    map['ZZXTNO'] = typeBody;
    map['SIZE1'] = size;
    map['MENGE'] = quantity;
    map['MEINS'] = unit;
    map['ZPIECE_NO'] = pieceNo;
    map['ZPIECE_NO_DB'] = outBoxLabelPieceNo;
    map['NAME1_LIF'] = supplierName;
    return map;
  }

  bool isOutBoxLabel() =>
      outBoxLabelNumber?.isEmpty == true &&
          sizeMaterialCode?.isEmpty == true &&
          sizeMaterialName?.isEmpty == true;
  bool isExisted(String code) => labelNumber == code || outBoxLabelNumber == code;
}

class DistributableInfo {
  int ascriptionId = -1; //归属ID
  double qty = 0.0;

  DistributableInfo(this.ascriptionId, this.qty); //分配数
}

class PickingOrderMaterialInfo {
  bool select = true;
  String dispatchNumber = '';
  String machineNumber = '';
  String material = '';
  String process = '';
  String dispatchDate = '';
  List<SapProductionPickingDetailOrderInfo> materialList = [];
  List<double> remainderList = [];
  List<double> pickQtyList = [];

  bool canPicking(int index) =>
      (materialList[index].lineStock ?? 0) > 0 || pickQtyList[index] > 0;

  PickingOrderMaterialInfo.fromData(
    List<SapProductionPickingDetailOrderInfo> data,
    bool isSelect,
  ) {
    dispatchNumber = data.first.dispatchNumber ?? '';
    machineNumber = data.first.machineNumber ?? '';
    process = data.first.process ?? '';
    dispatchDate = data.first.dispatchDate ?? '';
    groupBy(data, (v) => v.materialNumber).forEach((k, v) {
      var pickQty = 0.0;
      var remainder = 0.0;
      for (var it in v) {
        remainder = remainder.add(it.demandQty.sub(it.deliveryQty ?? 0));
        pickQty = pickQty.add(
            (it.demandQty.sub(it.deliveryQty ?? 0)).sub(it.lineStock ?? 0));
      }
      var material = SapProductionPickingDetailOrderInfo(
        orderType: v.first.orderType,
        process: v.first.process,
        dispatchNumber: v.first.dispatchNumber,
        dispatchLineNumber: v.first.dispatchLineNumber,
        location: v.first.location,
        beyondFlag: v.first.beyondFlag,
        basicUnit: v.first.basicUnit,
        materialNumber: v.first.materialNumber,
        materialName: v.first.materialName,
        typeBody: v.first.typeBody,
        commonUnit: v.first.commonUnit,
        lineStock: v.first.lineStock,
      )..select = !isSelect;
      materialList.add(material);
      remainderList.add(remainder);
      pickQtyList.add(isSelect ? 0 : pickQty);
    });
    select = !isSelect;
  }
}

class PrintPickingDetailInfo {
  int dataId = -1; //数据ID
  bool select = true;
  double pickQty = 0;
  SapProductionPickingDetailOrderInfo order;

  PrintPickingDetailInfo.fromData(this.order) {
    pickQty = order.location == '1001'
        ? order.demandQty.sub(order.deliveryQty ?? 0)
        : 0;
  }

  bool canPicking() => (order.lineStock ?? 0) > 0 || pickQty > 0;
}

