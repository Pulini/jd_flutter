import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/base_data.dart';
import 'package:jd_flutter/bean/http/response/sap_picking_info.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/utils/web_api.dart';

class PalletCheckState {
  var labelList = <List<SapPalletDetailInfo>>[].obs;
  var newLabelList = <List<SapPalletDetailInfo>>[].obs;
  var palletNo = ''.obs;

  var isShowMoveOut = false;

  void getPalletInfo({
    required String pallet,
    required String labelId,
    required Function(List<SapPalletDetailInfo>) success,
    required Function(String) error,
  }) {
    sapPost(
      loading: 'sap_sales_shipment_getting_pallet_info_tips'.tr,
      method: webApiSapGetPalletInfo,
      body: {
        'ZTYPE': '',
        'ITEM': [
          {
            'ZFTRAYNO': pallet,
            'BQID': labelId,
            'ZZVBELN': '',
            'MATNR': '',
            'WERKS': '',
          }
        ],
      },
    ).then((response) async {
      if (response.resultCode == resultSuccess) {
        success.call(await compute(
          parseJsonToList,
          ParseJsonParams(response.data, SapPalletDetailInfo.fromJson),
        ));
      } else {
        error.call(response.message ?? 'query_default_error'.tr);
      }
    });
  }

  void partManage({
    required List<List<String>> list,
    required String operate,
    required Function(String) success,
    required Function(String) error,
  }) {
    sapPost(
      loading: operate == '01'
          ? 'pallet_check_moving_out'.tr
          : operate == '02'
              ? 'pallet_check_moving_in'.tr
              : 'pallet_check_transferring'.tr,
      method: webApiSapDeleteLabelFormPallet,
      body: {
        "ZUSNAM": userInfo?.number,
        "ZNAME_CN": userInfo?.name,
        "OPERATE": operate,
        "GT_REQITEMS": [
          for(var label in list)
            {
              "ZFTRAYNO": label.first,//托盘号
              "ZPIECE_NO": label.last,//件号-标签
            }
        ]
      },
    ).then((response) async {
      if (response.resultCode == resultSuccess) {
        success.call(response.message??'');
      } else {
        error.call(response.message ?? 'query_default_error'.tr);
      }
    });
  }


}
