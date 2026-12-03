import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hand_signature/signature.dart';
import 'package:jd_flutter/bean/http/response/worker_info.dart';
import 'package:jd_flutter/utils/utils.dart';
import 'package:jd_flutter/widget/worker_check_widget.dart';
import 'package:native_device_orientation/native_device_orientation.dart';

import 'custom_widget.dart';

/// 手写签名页：手写板上签名后返回签名图片数据
///
/// 使用说明：
/// - 作为独立路由打开：`final bytes = await Get.to(() => SignaturePage(name: '张三', callback: ...))`；
/// - [signature] 传入已有签名图片可直接查看（此时不进入重签状态），为空表示需要手写；
/// - 画笔参数固定为 `threshold: 3 / smoothRatio: 0.65 / velocityRange: 2`，旋转角度随设备方向自动调整；
/// - 确认后通过 [callback] 抛出签名的 PNG 字节（`ByteData`）。
///
/// 示例：
/// ```dart
/// Get.to(() => SignaturePage(
///   name: workerName,
///   callback: (bytes) => logic.saveSignature(bytes),
/// ));
/// ```
class SignaturePage extends StatefulWidget {
  /// 创建手写签名页
  const SignaturePage({
    super.key,
    this.signature,
    required this.name,
    required this.callback,
  });

  /// 已有签名图片数据，传入时展示为已签名状态；为 null 时需要用户手写
  final ByteData? signature;

  /// 签名人姓名（页面展示用）
  final String name;

  /// 签名确认回调，参数为 PNG 图片字节
  final Function(ByteData) callback;

  @override
  State<SignaturePage> createState() => _SignaturePageState();
}

/// 签名页状态：维护手写板控制器、重签标记与设备方向旋转
class _SignaturePageState extends State<SignaturePage> {
  var control = HandSignatureControl(
    initialSetup: const SignaturePathSetup(
      threshold: 3,
      smoothRatio: 0.65,
      velocityRange: 2,
    ),
  );
  late RxBool reSignature;
  var nDOC = NativeDeviceOrientationCommunicator();
  var quarterTurns = 0.obs;
  StreamSubscription<NativeDeviceOrientation>? _orientationSubscription;

  void _setOrientation(NativeDeviceOrientation orientation) {
    if (orientation == NativeDeviceOrientation.landscapeLeft) {
      quarterTurns.value = 3;
    } else if (orientation == NativeDeviceOrientation.landscapeRight) {
      quarterTurns.value = 1;
    } else if (orientation == NativeDeviceOrientation.portraitDown) {
      quarterTurns.value = 2;
    } else {
      quarterTurns.value = 0;
    }
  }

  @override
  void initState() {
    reSignature = (widget.signature == null).obs;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      nDOC
          .orientation(useSensor: false)
          .then((orientation) => _setOrientation(orientation));
    });
    _orientationSubscription = nDOC
        .onOrientationChanged(useSensor: false)
        .listen((orientation) => _setOrientation(orientation));
    super.initState();
  }

  @override
  void dispose() {
    _orientationSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: backgroundColor(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text('signature_tips'.tr),
          actions: [
            IconButton(
              onPressed: () {
                if (!reSignature.value) {
                  reSignature.value = true;
                } else {
                  control.clear();
                }
              },
              icon: const Icon(
                Icons.autorenew_outlined,
                color: Colors.red,
                size: 40,
              ),
            ),
            IconButton(
              onPressed: () {
                control.toImage(border: 0).then((image) {
                  if (image == null && widget.signature == null) {
                    showSnackBar(
                      message: 'signature_tips'.tr,
                      isWarning: true,
                    );
                  } else {
                    if (image != null) {
                      Get.back(result: image);
                      widget.callback.call(image);
                    }
                  }
                });
              },
              icon: const Icon(
                Icons.check_circle_outline,
                color: Colors.green,
                size: 40,
              ),
            ),
          ],
        ),
        body: Obx(() => RotatedBox(
              quarterTurns: quarterTurns.value,
              child: Container(
                margin: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
                color: Colors.grey.shade200,
                child: Stack(
                  children: [
                    Center(
                      child: Text(
                        widget.name,
                        style: TextStyle(
                          fontSize: 180,
                          color: Colors.black87.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints.expand(),
                      child: reSignature.value || widget.signature == null
                          ? HandSignature(
                              control: control,
                              drawer: const ShapeSignatureDrawer(
                                width: 1,
                                maxWidth: 10,
                                color: Colors.blueGrey,
                              ),
                            )
                          : Image.memory(
                              fit: BoxFit.cover,
                              widget.signature!.buffer.asUint8List(),
                            ),
                    ),
                  ],
                ),
              ),
            )),
      ),
    );
  }
}

/// 工号 + 手写签名页：先输入工号校验员工，再手写签名并一起回传
///
/// 使用说明：
/// - 作为独立路由打开；页面内输入工号（≥6 位自动查询），查询成功会回显员工头像与姓名；
/// - 必须校验到员工且完成签名后才能确认，确认时通过 [callback] 同时抛出员工信息与签名图片；
/// - 手写板与旋转逻辑同 [SignaturePage]。
///
/// 示例：
/// ```dart
/// Get.to(() => SignatureWithWorkerNumberPage(
///   hint: '请输入工号',
///   callback: (worker, signature) => logic.submit(worker, signature),
/// ));
/// ```
class SignatureWithWorkerNumberPage extends StatefulWidget {
  /// 创建工号 + 签名页
  const SignatureWithWorkerNumberPage({
    super.key,
    required this.hint,
    required this.callback,
  });

  /// 工号输入框提示文字
  final String hint;

  /// 确认回调，参数依次为校验到的员工信息与签名图片字节
  final Function(WorkerInfo, ByteData) callback;

  @override
  State<SignatureWithWorkerNumberPage> createState() =>
      _SignatureWithWorkerNumberPageState();
}

/// 工号签名页状态：维护员工查询结果、头像/姓名回显与手写板
class _SignatureWithWorkerNumberPageState
    extends State<SignatureWithWorkerNumberPage> {
  var control = HandSignatureControl(
    initialSetup: const SignaturePathSetup(
      threshold: 3,
      smoothRatio: 0.65,
      velocityRange: 2,
    ),
  );
  var nDOC = NativeDeviceOrientationCommunicator();
  var quarterTurns = 0.obs;
  StreamSubscription<NativeDeviceOrientation>? _orientationSubscription;
  WorkerInfo? worker;
  var avatar = ''.obs;
  var name = ''.obs;

  void _setOrientation(NativeDeviceOrientation orientation) {
    if (orientation == NativeDeviceOrientation.landscapeLeft) {
      quarterTurns.value = 3;
    } else if (orientation == NativeDeviceOrientation.landscapeRight) {
      quarterTurns.value = 1;
    } else if (orientation == NativeDeviceOrientation.portraitDown) {
      quarterTurns.value = 2;
    } else {
      quarterTurns.value = 0;
    }
  }

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      nDOC
          .orientation(useSensor: false)
          .then((orientation) => _setOrientation(orientation));
    });
    _orientationSubscription = nDOC
        .onOrientationChanged(useSensor: false)
        .listen((orientation) => _setOrientation(orientation));
    super.initState();
  }

  @override
  void dispose() {
    _orientationSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var width = getScreenSize().width;
    var height = getScreenSize().height;

    var workerCheck = WorkerCheck(
      init: worker?.empCode ?? '',
      hint: widget.hint,
      onChanged: (w) {
        worker = w;
        avatar.value = w?.picUrl ?? '';
        name.value = w?.empName ?? '';
        if (w == null) {
          control.clear();
        }
      },
    );

    var avatarImage = AspectRatio(
      aspectRatio: 1 / 1,
      child: Obx(() => ClipOval(
            child: avatar.isEmpty
                ? Icon(
                    Icons.account_circle,
                    size: 120,
                    color: Colors.grey.shade300,
                  )
                : CachedNetworkImage(
                    imageUrl: avatar.value,
                    fit: BoxFit.fill,
                  ),
          )),
    );

    var signature = ConstrainedBox(
      constraints: const BoxConstraints.expand(),
      child: HandSignature(
        control: control,
        drawer: const ShapeSignatureDrawer(
          width: 1,
          maxWidth: 10,
          color: Colors.blueGrey,
        ),
      ),
    );

    return Container(
      decoration: backgroundColor(),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text('signature_tips'.tr),
          actions: [
            IconButton(
              onPressed: () => control.clear(),
              icon: const Icon(
                Icons.autorenew_outlined,
                color: Colors.red,
                size: 40,
              ),
            ),
            IconButton(
              onPressed: () {
                control.toImage(border: 0).then((image) {
                  if (image == null) {
                    showSnackBar(
                      message: 'signature_tips'.tr,
                      isWarning: true,
                    );
                  } else {
                    Get.back(result: image);
                    widget.callback.call(worker!, image);
                  }
                });
              },
              icon: const Icon(
                Icons.check_circle_outline,
                color: Colors.green,
                size: 40,
              ),
            ),
          ],
        ),
        body: width < height
            ? Container(
                margin: const EdgeInsets.only(left: 10, right: 10, bottom: 10),
                child: Stack(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 90),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.grey.shade200,
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            left: 0,
                            top: 90,
                            right: 0,
                            bottom: 0,
                            child: Obx(() => Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    for (var s in name.split(''))
                                      Text(
                                        s,
                                        style: TextStyle(
                                          fontSize: 180,
                                          color: Colors.black87
                                              .withValues(alpha: 0.1),
                                        ),
                                      ),
                                  ],
                                )),
                          ),
                          RotatedBox(
                            quarterTurns: quarterTurns.value,
                            child: signature,
                          )
                        ],
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 30,
                      child: SizedBox(
                        width: getScreenSize().width - 220,
                        child: workerCheck,
                      ),
                    ),
                    Positioned(
                      right: 10,
                      top: 0,
                      child: SizedBox(
                        width: 180,
                        height: 180,
                        child: avatarImage,
                      ),
                    ),
                  ],
                ),
              )
            : Container(
                margin: const EdgeInsets.only(left: 10, right: 10, bottom: 10),
                child: Row(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(right: 10),
                      width: 200,
                      child: ListView(
                        children: [
                          avatarImage,
                          workerCheck,
                        ],
                      ),
                    ),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.grey.shade200,
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              left: 0,
                              top: 0,
                              right: 0,
                              bottom: 0,
                              child: Obx(() => Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      for (var s in name.split(''))
                                        Text(
                                          s,
                                          style: TextStyle(
                                            fontSize: 180,
                                            color: Colors.black87
                                                .withValues(alpha: 0.1),
                                          ),
                                        ),
                                    ],
                                  )),
                            ),
                            RotatedBox(
                              quarterTurns: quarterTurns.value,
                              child: signature,
                            )
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
