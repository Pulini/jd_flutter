class ShowProcessBarcodeInfo {
  ShowProcessBarcodeInfo({
    this.barCode,
    this.size,
    this.dispatchNo,
    this.use,
    this.unit,
    this.qty,
    this.num,


  });


  String? barCode;    //外箱条码
  String? size;    //尺码
  String? dispatchNo;    //派工单号
  bool? use;    //是否使用
  String? unit;    //单位
  String? qty;    //数量
  String? num;    //序列号

Map<String, Object?> toJson()=>{
  'barCode': barCode,
  'size': size,
  'dispatchNo': dispatchNo,
  'use': use,
  'unit': unit,
  'qty': qty,
  'num': num,
};
}




