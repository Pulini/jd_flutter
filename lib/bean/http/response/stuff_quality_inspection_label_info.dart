import 'package:jd_flutter/utils/extension_util.dart';

class StuffQualityInspectionLabelInfo {
  bool select = false;

  String? barCode; //条码  BQID
  String? number; //标签项目号  BQITEM
  String? deliveryNum; //送货单号  ZDELINO
  String? label; //件号-标签  ZPIECE_NO
  String? materialCode; //物料编号  MATNR
  String? materialName; //物料名称  ZMAKTX
  double? boxQty; //装箱数量  ZXNUM
  String? unit; //单位  MEINS
  String? size; //尺码  SIZE1
  double? volume; //体积  LADEVOL
  double? grossWeight; //毛重  BRGEW
  double? netWeight; //净重  NTGEW
  double? unqualified=0.0; //不合格
  double? short=0.0; //短码
  List<LabelInstructionInfo>? instructions; //指令集


  StuffQualityInspectionLabelInfo({
    this.barCode,
    this.number,
    this.deliveryNum,
    this.label,
    this.materialCode,
    this.materialName,
    this.boxQty,
    this.unit,
    this.volume,
    this.grossWeight,
    this.netWeight,
    this.unqualified,
    this.short,
    this.size,
    this.instructions ,

  });

  StuffQualityInspectionLabelInfo.fromJson(dynamic json) {
    barCode = JsonParse.str(json['BQID']);
    number = JsonParse.str(json['BQITEM']);
    deliveryNum = JsonParse.str(json['ZDELINO']);
    label = JsonParse.str(json['ZPIECE_NO']);
    materialCode = JsonParse.str(json['MATNR']);
    materialName = JsonParse.str(json['ZMAKTX']);
    boxQty = JsonParse.toDouble(json['ZXNUM']);
    unit = JsonParse.str(json['MEINS']);
    volume = JsonParse.toDouble(json['LADEVOL']);
    grossWeight = JsonParse.toDouble(json['BRGEW']);
    netWeight = JsonParse.toDouble(json['NTGEW']);
    size = JsonParse.str(json['SIZE1']);
    instructions =[for(var item in json['VBELNLIST']) LabelInstructionInfo.fromJson(item)];
  }
}
class LabelInstructionInfo{
  String? instruction;
  double? qty;
  LabelInstructionInfo({
    this.instruction,
    this.qty,
  });
  LabelInstructionInfo.fromJson(dynamic json) {
    instruction = JsonParse.str(json['VBELN']);
    qty = JsonParse.toDouble(json['ZTEMPREQTY']);
  }
}
