import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/photo_bean.dart';
import 'package:jd_flutter/bean/http/response/visit_get_detail_info.dart';
import 'package:jd_flutter/bean/http/response/visit_photo_bean.dart';
import 'package:jd_flutter/fun/management/visit_register/visit_register_logic.dart';

import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';

/// 来访登记-明细页：查看来访详情与照片
///
/// 使用说明：作为独立路由打开；内容只读。
class VisitRegisterDetailPage extends StatefulWidget {
  //来访登记详情页 离场
  const VisitRegisterDetailPage({super.key});

  @override
  State<VisitRegisterDetailPage> createState() =>
      _VisitRegisterDetailPageState();
}

class _VisitRegisterDetailPageState extends State<VisitRegisterDetailPage> {
  final logic = Get.find<VisitRegisterLogic>();
  final state = Get.find<VisitRegisterLogic>().state;
  var hintStyle = const TextStyle(color: Colors.black);
  var textStyle = TextStyle(color: Colors.blue.shade900);

  var line = const Divider(
    height: 10,
  );
  var inputNumber = [
    FilteringTextInputFormatter.allow(RegExp('[0-9]')),
  ];

  Row _text(String title, String? text1) {
    return Row(
      children: [
        Container(
          width: 90,
          margin: const EdgeInsets.only(right: 10),
          alignment: Alignment.centerRight,
          child: Text(title, style: hintStyle),
        ),
        Expanded(
          child: Text(text1 ?? '', style: textStyle),
        ),
      ],
    );
  }

  Padding _peoplePhotos() {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          GestureDetector(
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CachedNetworkImage(
                    imageUrl: state.dataDetail.cardPic!,
                    width: 150,
                    height: 150,
                    fit: BoxFit.cover,
                    errorWidget: (context, error, stackTrace) {
                      return const Icon(
                        Icons.person_outline,
                        color: Colors.black12,
                        size: 50,
                      );
                    },
                  ),
                ),
                Text('visit_details_card_picture'.tr),
              ],
            ),
          ),
          GestureDetector(
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CachedNetworkImage(
                    imageUrl: state.dataDetail.peoPic!,
                    width: 150,
                    height: 150,
                    fit: BoxFit.cover,
                    errorWidget: (context, error, stackTrace) {
                      return const Icon(
                        Icons.person_outline,
                        color: Colors.black12,
                        size: 50,
                      );
                    },
                  ),
                ),
                Text('visit_details_face_picture'.tr),
              ],
            ),
          )
        ],
      ),
    );
  }

  List<dynamic> _inspectList(VisitGetDetailInfo data) {
    if (data.carType == '拖车') {
      return [
        _text('visit_details_wheel_area_inspection'.tr, data.carBottom),
        line,
        _text('visit_details_external_inspection'.tr, data.carExterior),
        line,
        _text('visit_details_tail_inspection'.tr, data.carRear),
        line,
        _text('visit_details_Driver_cab_inspection'.tr, data.carCab),
        line,
        _text('visit_details_landing_gear'.tr, data.landingGear),
        line,
        _text('visit_details_remark'.tr, data.note),
        line,
      ];
    } else {
      return [
        const SizedBox(
          height: 1,
        )
      ];
    }
  }

  Padding _clickButton() {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            onPressed: ()=>logic.updateLeaveFVisit(),
            child: Text(
              'visit_departure'.tr,
              style: const TextStyle(color: Colors.white),
            )),
      ),
    );
  }


  Widget _comeListView() => _VisitRegisterPhotoList(
        pics: state.dataDetail.visitPics,
      );

  Container _leavePhotoItem(VisitPhotoBean data, int index) {
    return Container(
        margin: const EdgeInsets.only(left: 20),
        child: GestureDetector(
          onTap: () {
            if (index == 5) {
              msgDialog(content: 'visit_details_unable_to_add_more_images'.tr);
            } else {
              if (data.typeAdd == "0") {
                takePhoto(callback: (f) {
                  logic.addPicture(f.toBase64(), false);
                });
              }
            }
          },
          child: data.typeAdd != '0'
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    base64Decode(data.photo!),
                    gaplessPlayback: true,
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                  ),
                )
              : const Icon(
                  Icons.add_a_photo_outlined,
                  color: Colors.blueAccent,
                  size: 50,
                ),
        ));
  }

  Obx _leaveListView() {
    return Obx(() => Container(
        margin: const EdgeInsets.only(left: 20, right: 20),
        height: 100,
        width: 100,
        decoration: BoxDecoration(
          //背景
          borderRadius: const BorderRadius.all(Radius.circular(4.0)),
          //设置四周边框
          border: Border.all(width: 1, color: Colors.blue),
        ),
        child: ListView.builder(
          padding: const EdgeInsets.all(8),
          scrollDirection: Axis.horizontal,
          itemCount: state.upLeavePicture.length,
          itemBuilder: (BuildContext context, int index) =>
              _leavePhotoItem(state.upLeavePicture.toList()[index], index),
        )));
  }

  Widget _showLeaveListView() => _VisitRegisterPhotoList(
        pics: state.dataDetail.leavePics,
      );

  Text _subTitle(String title) {
    return Text(
      //子标题
      textAlign: TextAlign.center,
      title,
      style: const TextStyle(
          color: Colors.green, fontWeight: FontWeight.w900, fontSize: 18),
    );
  }

  List<Widget> _showCarList(VisitGetDetailInfo data) {
    if (data.carType!.isEmpty) {
      return [
        const SizedBox(
          height: 5,
        )
      ];
    } else {
      return [
        _text('visit_details_car_type'.tr, data.carType),
        line,
        _text('visit_details_license_plate_number'.tr, data.carNo),
        line
      ];
    }
  }

  List<Widget> _textList(VisitGetDetailInfo data) {
    //是离场
    return <Widget>[
      _text('visit_details_id_card'.tr, data.iDCard),
      line,
      _text('visit_details_name'.tr, data.name),
      line,
      _text('visit_details_phone'.tr, data.phone),
      line,
      _text('visit_details_unit'.tr, data.unit),
      line,
      _text('visit_details_number_of_visitors'.tr, data.visitorNum),
      line,
      _text('visit_details_factory_area'.tr, data.visitedFactory),
      line,
      _text('visit_details_name_of_interviewee'.tr, data.intervieweeName),
      line,
      _text('visit_details_interviewed_department'.tr, data.visitedDept),
      line,
      _text('visit_details_zone_of_action'.tr, data.actionZone),
      line,
      _text('visit_details_visitor_id_number'.tr, data.credentials),
      line,
      _text('visit_details_reason_for_visit'.tr, data.subjectMatter),
      if (state.dataDetail.cardPic!.isNotEmpty ||
          state.dataDetail.peoPic!.isNotEmpty)
        _peoplePhotos(),
      if (data.carNo!.isNotEmpty) ...[
        const SizedBox(height: 10),
        line,
        _subTitle('visit_details_vehicle_information'.tr),
        const SizedBox(height: 10),
      ],
      ..._inspectList(state.dataDetail),
      ..._showCarList(data),
      if (state.dataDetail.ownGoods!.isNotEmpty) ...[
        _text(
            'visit_details_bring_your_own_goods'.tr, state.dataDetail.ownGoods),
        line
      ],
      _text('visit_details_on_duty_security_guard'.tr,
          state.dataDetail.securityStaff),
      line,
      state.dataDetail.visitPics!.isNotEmpty
          ? _subTitle('visit_details_visits_photo'.tr)
          : const SizedBox(height: 1),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: 'visit_document_details'.tr,
      body: ListView(
        padding: const EdgeInsets.only(left: 20, right: 20),
        children: [
          const SizedBox(height: 10),
          ..._textList(state.dataDetail), //详情内容
          _comeListView(),
          _subTitle('visit_details_departure_photos'.tr),
          const SizedBox(height: 10),
          state.dataDetail.leaveTime!.isEmpty ?  _leaveListView() : _showLeaveListView(),
          if (state.dataDetail.leaveTime!.isEmpty) _clickButton(),
        ],
      ),
    );
  }
}

/// 来访照片列表容器（横向展示多张照片）
///
/// 使用说明：[pics] 为照片数据集合，为空时不渲染。
class _VisitRegisterPhotoList extends StatelessWidget {
  final List<PhotoBean>? pics;

  const _VisitRegisterPhotoList({required this.pics});

  @override
  Widget build(BuildContext context) {
    if (pics != null && pics!.isNotEmpty) {
      return Container(
        margin: const EdgeInsets.only(left: 20, right: 20),
        height: 100,
        width: 100,
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(4.0)),
          border: Border.all(width: 1, color: Colors.blue),
        ),
        child: ListView.builder(
          padding: const EdgeInsets.all(8),
          scrollDirection: Axis.horizontal,
          itemCount: pics!.length,
          itemBuilder: (BuildContext context, int index) =>
              _VisitRegisterComePhotoItem(photoUrl: pics![index].photo),
        ),
      );
    } else {
      return const SizedBox(height: 1);
    }
  }
}

/// 来访照片项（网络图 + 点击查看大图）
///
/// 使用说明：[photoUrl] 为图片地址。
class _VisitRegisterComePhotoItem extends StatelessWidget {
  final String? photoUrl;

  const _VisitRegisterComePhotoItem({required this.photoUrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 20),
      child: GestureDetector(
        child: photoUrl != null && photoUrl!.isNotEmpty
            ? ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: CachedNetworkImage(
                  imageUrl: photoUrl!,
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  errorWidget: (context, error, stackTrace) {
                    return const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 50,
                    );
                  },
                ),
              )
            : const Icon(
                Icons.error_outline_outlined,
                color: Colors.blueAccent,
                size: 50,
              ),
      ),
    );
  }
}
