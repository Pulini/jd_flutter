import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jd_flutter/bean/http/response/bar_code.dart';
import 'package:jd_flutter/bean/http/response/base_data.dart';
import 'package:jd_flutter/bean/http/response/leader_info.dart';
import 'package:jd_flutter/bean/http/response/process_specification_info.dart';
import 'package:jd_flutter/bean/http/response/sap_purchase_stock_in_info.dart';
import 'package:jd_flutter/bean/http/response/user_info.dart';
import 'package:jd_flutter/bean/http/response/version_info.dart';
import 'package:jd_flutter/bean/http/response/worker_info.dart';
import 'package:jd_flutter/bean/http/response/workshop_planning_info.dart';
import 'package:jd_flutter/constant.dart';
import 'package:jd_flutter/utils/extension_util.dart';
import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'package:jd_flutter/widget/downloader.dart';
import 'package:jd_flutter/widget/picker/picker_item.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite/sqflite.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_init.dart';
import 'web_api.dart';

SnackbarController? snackbarController;
SnackbarStatus? snackbarStatus;
UserInfo? userInfo;

// 保存SP数据
void spSave(String key, Object value) {
  if (value is String) {
    sharedPreferences().setString(key, value);
    logger.d('save\nclass:${value.runtimeType}\nkey:$key\nvalue:$value');
  } else if (value is int) {
    sharedPreferences().setInt(key, value);
    logger.d('save\nclass:${value.runtimeType}\nkey:$key\nvalue:$value');
  } else if (value is double) {
    sharedPreferences().setDouble(key, value);
    logger.d('save\nclass:${value.runtimeType}\nkey:$key\nvalue:$value');
  } else if (value is bool) {
    sharedPreferences().setBool(key, value);
    logger.d('save\nclass:${value.runtimeType}\nkey:$key\nvalue:$value');
  } else if (value is List<String>) {
    sharedPreferences().setStringList(key, value);
    logger.d('save\nclass:${value.runtimeType}\nkey:$key\nvalue:$value');
  } else {
    logger.e('error\nclass:${value.runtimeType}');
  }
}

// 获取SP数据
dynamic spGet(String key) {
  try {
    var value = sharedPreferences().get(key);
    logger.d('read\nclass:${value.runtimeType}\nkey:$key\nvalue:$value');
    switch (value.runtimeType) {
      case const (String):
        return value ?? '';
      case const (int):
        return value ?? 0;
      case const (double):
        return value ?? 0.0;
      case const (bool):
        return value ?? false;
      case const (List<Object?>):
        return sharedPreferences().getStringList(key) ?? [];
      default:
        return value;
    }
  } catch (e) {
    debugPrint('$key--------read sp error-------');
    return null;
  }
}

//获取用户数据
UserInfo? getUserInfo() {
  try {
    var spUserInfo = sharedPreferences().get(spSaveUserInfo) as String?;
    debugPrint('spUserInfo=$spUserInfo');
    if (spUserInfo != null) {
      return UserInfo.fromJson(jsonDecode(spUserInfo));
    }
  } on Error catch (e) {
    logger.e(e.runtimeType);
  } on Exception catch (e) {
    logger.e(e.runtimeType);
  }
  return null;
}

//获取设备唯一码
String getDeviceID() {
  if (GetPlatform.isAndroid) {
    return (deviceInfo() as AndroidDeviceInfo).id;
  }
  if (GetPlatform.isIOS) {
    return (deviceInfo() as IosDeviceInfo).identifierForVendor ?? '';
  }
  if (GetPlatform.isWeb) {
    return (deviceInfo() as WebBrowserInfo).userAgent ?? '';
  }
  if (GetPlatform.isWindows) {
    return (deviceInfo() as WindowsDeviceInfo).productId;
  }
  if (GetPlatform.isLinux) {
    return (deviceInfo() as LinuxDeviceInfo).machineId ?? '';
  }
  if (GetPlatform.isMacOS) {
    return (deviceInfo() as MacOsDeviceInfo).systemGUID ?? '';
  }
  return '';
}

//获取设备名称
String getDeviceName() {
  if (GetPlatform.isAndroid) {
    return (deviceInfo() as AndroidDeviceInfo).model;
  }
  if (GetPlatform.isIOS) {
    return (deviceInfo() as IosDeviceInfo).model;
  }
  if (GetPlatform.isWeb) {
    return (deviceInfo() as WebBrowserInfo).vendor ?? '';
  }
  if (GetPlatform.isWindows) {
    return (deviceInfo() as WindowsDeviceInfo).deviceId;
  }
  if (GetPlatform.isLinux) {
    return (deviceInfo() as LinuxDeviceInfo).name;
  }
  if (GetPlatform.isMacOS) {
    return (deviceInfo() as MacOsDeviceInfo).computerName;
  }
  return '';
}

//隐藏键盘而不丢失文本字段焦点：
void hideKeyBoard() {
  SystemChannels.textInput.invokeMethod('TextInput.hide');
}

void loggerF(Map<String, dynamic> map) {
  if (map.toString().length > 500) {
    map['日志类型'] = '异步打印日志';
    compute(_logF, map).onError((e, s) {
      logger.f(map);
    });
  } else {
    map['日志类型'] = '直接打印日志';
    logger.f(map);
  }
}

void _logF(Map<String, dynamic> data) {
  logger.f(data);
}

class TapUtil {
  static Function() debounce(Function() fn) {
    Timer? debounce;
    return () {
      // 还在时间之内，抛弃上一次
      if (debounce?.isActive ?? false) {
        debounce?.cancel();
      } else {
        fn.call();
      }
      debounce = Timer(const Duration(seconds: 2), () {
        debounce?.cancel();
        debounce = null;
      });
    };
  }
}

// 权限检查
bool checkUserPermission(String code) {
  return userInfo?.jurisdictionList?.any((v) => v.jid == code) ?? false;
}

//Launch启动器
Future<void> goLaunch(Uri uri) async {
  if (!await launchUrl(uri)) {
    throw Exception('Could not launch $uri');
  }
}

//获取服务器版本信息
void getVersionInfo(
  bool showLoading, {
  Function? noUpdate,
  required Function(VersionInfo) needUpdate,
  required Function(String) error,
}) {
  httpGet(
    method: webApiCheckVersion,
    loading: showLoading ? 'checking_version'.tr : '',
  ).then((versionInfoCallback) {
    if (versionInfoCallback.resultCode == resultSuccess) {
      logger.i(packageInfo());
      var versionInfo = VersionInfo.fromJson(versionInfoCallback.data);
      if (packageInfo().version.replaceAll('.', '').toIntTry() <
          versionInfo.versionName!.replaceAll('.', '').toIntTry()) {
        needUpdate.call(versionInfo);
      } else {
        noUpdate?.call();
      }
    } else {
      error.call(versionInfoCallback.message ?? '');
    }
  });
}

//更新app
void upData() {
  httpGet(
    method: webApiCheckVersion,
    loading: 'checking_version'.tr,
  ).then((versionInfoCallback) {
    if (versionInfoCallback.resultCode == resultSuccess) {
      logger.i(packageInfo());
      if (versionInfoCallback.baseUrl == getMesBaseUrl().value) {
        doUpdate(version: VersionInfo.fromJson(versionInfoCallback.data));
      }
    } else {
      errorDialog(content: versionInfoCallback.message);
    }
  });
}

//获取员工信息
void getWorkerInfo({
  String? number,
  String? department,
  required Function(List<WorkerInfo>) workers,
  required Function(String) error,
}) {
  httpGet(method: webApiGetWorkerInfo, params: {
    'EmpNumber': number??'',
    'DeptmentID': department??'',
  }).then((worker) {
    if (worker.resultCode == resultSuccess) {
      workers.call([for (var json in worker.data) WorkerInfo.fromJson(json)]);
    } else {
      error.call(worker.message ?? '');
    }
  });
}

void checkStockLeaderConfig({
  String? showLoading,
  required String type,
  required String number,
  required String factoryNumber,
  required String stockNumber,
  required Function(List<LeaderInfo>) hasConfig,
  required Function() noConfig,
  required Function(String) error,
}) {
  httpGet(
    loading: showLoading,
    method: webApiGetStockFaceConfig,
    params: {
      'BillType': type,
      'EmpCode': number,
      'SapFactoryNumber': factoryNumber,
      'SapStockNumber': stockNumber,
    },
  ).then((config) {
    if (config.resultCode == resultSuccess) {
      var data = LeaderConfigInfo.fromJson(config.data);
      if (data.isEnableFaceRecognition == true) {
        hasConfig.call(data.leaderList ?? []);
      } else {
        noConfig.call();
      }
    } else {
      error.call(config.message ?? 'query_default_error'.tr);
    }
  });
}

void getProcessManual({
  required String typeBody,
  required Function(List<ProcessSpecificationInfo>) manualList,
  required Function(String) error,
}) {
  if (typeBody.isEmpty) {
    showSnackBar(message: 'view_process_specification_query_hint'.tr);
    return;
  }
  httpGet(
    loading: 'view_process_specification_querying'.tr,
    method: webApiGetProcessSpecificationList,
    params: {
      'Product': typeBody,
    },
  ).then((response) {
    if (response.resultCode == resultSuccess) {
      manualList([
        for (var item in response.data) ProcessSpecificationInfo.fromJson(item)
      ]);
    } else {
      error.call(response.message ?? 'query_default_error'.tr);
    }
  });
}

void getAlreadyInStockBarCode({
  required BarCodeReportType type,
  required Function(List<UsedBarCodeInfo>) success,
  required Function(String) error,
}) {
  httpGet(
    method: webApiGetBarCodeStatusByDepartmentID,
    params: {
      'Type': type.text,
      'DepartmentID': userInfo?.departmentID,
    },
  ).then((response) async {
    if (response.resultCode == resultSuccess) {
      success.call(await compute(
        parseJsonToList,
        ParseJsonParams(
          response.data,
          UsedBarCodeInfo.fromJson,
        ),
      ));
    } else {
      error.call(response.message ?? 'query_default_error'.tr);
    }
  });
}

void getWaitInStockBarCodeReport({
  required List<BarCodeInfo> barCodeList,
  required BarCodeReportType type,
  bool reverse = false,
  int? processFlowID,
  String? processNodeName,
  int? organizeID,
  int? defaultStockID,
  int? userID,
  required Function(dynamic) success,
  required Function(String) error,
}) {
  httpPost(
    loading: 'utils_getting_summary'.tr,
    method: webApiNewGetSubmitBarCodeReport,
    body: {
      'BarCodeList': [
        for (var item in barCodeList)
          {
            'BarCode': item.code,
            'PalletNo': item.palletNo,
          }
      ],
      'BillTypeID': type.value,
      'Red': reverse,
      'ProcessFlowID': processFlowID ?? 0,
      'ProcessNodeName':'',
      'OrganizeID': organizeID ?? userInfo?.organizeID,
      'DefaultStockID': defaultStockID ?? userInfo?.defaultStockID,
      'UserID': userID ?? userInfo?.userID,
    },
  ).then((response) {
    if (response.resultCode == resultSuccess) {
      success.call(response.data);
    } else {
      error.call(response.message ?? 'query_default_error'.tr);
    }
  });
}

String getDateYMD({DateTime? time}) {
  DateTime now = time ?? DateTime.now();
  var y = now.year.toString();
  var m = now.month.toString();
  if (m.length == 1) m = '0$m';
  var d = now.day.toString();
  if (d.length == 1) d = '0$d';
  return '$y-$m-$d';
}

String getTimeHms({DateTime? time}) {
  DateTime now = time ?? DateTime.now();
  var h = now.hour.toString();
  if (h.length == 1) h = '0$h';
  var m = now.minute.toString();
  if (m.length == 1) m = '0$m';
  var s = now.second.toString();
  if (s.length == 1) s = '0$s';

  return '$h:$m:$s';
}

String getDateSapYMD({DateTime? time}) {
  DateTime now;
  if (time == null) {
    now = DateTime.now();
  } else {
    now = time;
  }
  var y = now.year.toString();
  var m = now.month.toString();
  if (m.length == 1) m = '0$m';
  var d = now.day.toString();
  if (d.length == 1) d = '0$d';
  return '$y$m$d';
}

String getDateYMDHM({DateTime? time}) {
  DateTime now = time ?? DateTime.now();
  var y = now.year.toString();
  var m = now.month.toString().padLeft(2, '0');
  var d = now.day.toString().padLeft(2, '0');
  var h = now.hour.toString().padLeft(2, '0');
  var min = now.minute.toString().padLeft(2, '0');
  return '$y-$m-$d $h:$min';
}

Widget visitButtonWidget({
  required String title,
  required Function click,
}) {
  return Padding(
    padding: const EdgeInsets.all(10),
    child: SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.lightBlueAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
        onPressed: () {
          click.call();
        },
        child: Text(
          title,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    ),
  );
}

Future<Database> openDb() async {
  return openDatabase(join(await getDatabasesPath(), jdDatabase));
}

String getCurrentTime({DateTime? time}) {
  DateTime now = time ?? DateTime.now();
  var year = now.year.toString();
  var month = now.month.toString();
  if (month.length == 1) month = '0$month';
  var day = now.day.toString();
  if (day.length == 1) day = '0$day';
  var hour = now.hour.toString();
  if (hour.length == 1) hour = '0$hour';
  var minute = now.minute.toString();
  if (minute.length == 1) minute = '0$minute';
  var second = now.second.toString();
  if (second.length == 1) second = '0$second';
  return '$year-$month-$day $hour:$minute:$second';
}

void checkUrlType({
  required String url,
  required Function(String) jdPdf,
  required Function(String) web,
}) {
  if (url.endsWith('pdf') && url.contains('url=')) {
    jdPdf.call(extractUrl(url));
  } else {
    web.call(url);
  }
}

String extractUrl(String url) {
  int startIndex = 0;
  if (url.contains('url=')) {
    startIndex = url.indexOf('url=') + 4;
  }
  return escapeDecode(url.substring(startIndex));
}

String escapeDecode(String input) {
  // 使用正则表达式匹配所有的 \uXXXX 格式的 Unicode 编码
  final RegExp unicodeRegex = RegExp('%u([0-9a-fA-F]{4})');

  // 替换所有匹配的 Unicode 编码
  return input.replaceAllMapped(unicodeRegex, (Match match) {
    String hex = match.group(1)!;
    int codePoint = int.parse(hex, radix: 16);
    return String.fromCharCode(codePoint);
  });
}

String escapeEncode(String originalString) {
  return originalString.codeUnits
      .map((codeUnit) => '%u${codeUnit.toRadixString(16).padLeft(4, '0')}')
      .join()
      .replaceAllMapped(
        RegExp(r'\\u([0-9A-Fa-f]{4})'),
        (match) => String.fromCharCode(int.parse(match.group(1)!, radix: 16)),
      );
}

bool containsChinese(String input) {
  // 使用正则表达式匹配中文字符
  final RegExp chineseRegex = RegExp(r'[\u4e00-\u9fff]');

  // 检查字符串中是否存在匹配的中文字符
  return chineseRegex.hasMatch(input);
}

class KeyboardInterceptors {
  String _buffer = '';

  bool handleKeyEvent(KeyEvent event, Function(String) callback) {
    if (event is KeyDownEvent) {
      String keyLabel = event.logicalKey.keyLabel;
      debugPrint('key: $keyLabel  buffer: $_buffer');
      // 处理回车键
      if (event.logicalKey == LogicalKeyboardKey.enter) {
        if (_buffer.isNotEmpty) {
          callback(_buffer);
          _buffer = '';
        }
        return true;
      }

      // 忽略修饰键
      if (_isModifierKey(event.logicalKey)) {
        return true; // 修饰键被处理，但不影响输入缓冲
      }

      // 只处理单字符输入
      if (keyLabel.isNotEmpty && keyLabel.length == 1) {
        _buffer += keyLabel;
      }

      return true;
    }
    return false;
  }

  bool _isModifierKey(LogicalKeyboardKey key) {
    return key.keyId >= 0x00000000 &&
        key.keyId <= 0x000000FF &&
        (key == LogicalKeyboardKey.shiftLeft ||
            key == LogicalKeyboardKey.shiftRight ||
            key == LogicalKeyboardKey.controlLeft ||
            key == LogicalKeyboardKey.controlRight ||
            key == LogicalKeyboardKey.altLeft ||
            key == LogicalKeyboardKey.altRight ||
            key == LogicalKeyboardKey.metaLeft ||
            key == LogicalKeyboardKey.metaRight ||
            key == LogicalKeyboardKey.capsLock ||
            key == LogicalKeyboardKey.tab ||
            key == LogicalKeyboardKey.escape ||
            key == LogicalKeyboardKey.backspace ||
            key == LogicalKeyboardKey.delete ||
            key == LogicalKeyboardKey.arrowUp ||
            key == LogicalKeyboardKey.arrowDown ||
            key == LogicalKeyboardKey.arrowLeft ||
            key == LogicalKeyboardKey.arrowRight);
  }

  void clearBuffer() {
    _buffer = '';
  }
}

Future<void> weighbridgeOpen() async {
  await const MethodChannel(channelWeighbridge).invokeMethod('WeighbridgeOpen');
}

Future<void> weighbridgeDestroy() async {
  await const MethodChannel(channelWeighbridge)
      .invokeMethod('WeighbridgeDestroy');
}

Future<void> isStartKeyListener(bool isStartKeyListener) async {
  await const MethodChannel(channelOther)
      .invokeMethod('isStartKeyListener', isStartKeyListener);
}

void weighbridgeListener({
  required Function() usbAttached,
  required Function(String) weighbridgeState,
  required Function(double) readWeight,
}) {
  debugPrint('weighbridge 注册监听');
  const MethodChannel(channelWeighbridge).setMethodCallHandler((call) {
    switch (call.method) {
      case 'WeighbridgeState':
        {
          weighbridgeState.call(call.arguments);
        }
        break;
      case 'WeighbridgeRead':
        {
          readWeight.call(call.arguments);
        }
        break;
    }
    return Future.value(call);
  });
  const MethodChannel(channelUsb).setMethodCallHandler((call) {
    switch (call.method) {
      case 'UsbState':
        {
          if (call.arguments == 'Attached') {
            debugPrint('USB设备插入');
            usbAttached.call();
          }
        }
        break;
    }
    return Future.value(call);
  });
}

double randomDouble(double min, double max) =>
    min + Random().nextDouble() * (max - min);

//dp转换成px
int dp2Px(double dp, BuildContext context) {
  MediaQueryData mq = MediaQuery.of(context);
  // 屏幕密度
  double pixelRatio = mq.devicePixelRatio;

  return (dp * pixelRatio + 1).toInt();
}

///华为flutter肢体库 活体检测+人脸对比，！！！官方活体检测只能竖屏开启！！！
// Future<void> livenFaceVerify({
//   required String templateFacePath,
//   required Function(Uint8List) verifySuccess,
//   required Function(String) verifyError,
// }) async {
//   var livenessResult = await MLLivenessCapture().startDetect(detectMask: true);
//   if (livenessResult.isLive != null && livenessResult.isLive!) {
//     var livenessFace = await livenessResult.bitmap?.saveToFile('LivenessFace');
//     if (livenessFace != null) {
//       var analyzer = MLFaceVerificationAnalyzer();
//       await analyzer.setTemplateFace(templateFacePath, 1);
//       var result = await analyzer.asyncAnalyseFrame(livenessFace);
//       await analyzer.stop();
//       if (result.first.similarity > 0.75) {
//         verifySuccess.call(livenessResult.bitmap!);
//       } else {
//         verifyError.call(
//             '人脸对比相似度：${(result.first.similarity * 100 as double).toFixed(2)}%，照片与本人不符！');
//       }
//     } else {
//       verifyError.call('文件保存失败！');
//     }
//   } else {
//     verifyError.call('不是活体！');
//   }
// }

void livenFaceVerification({
  required String faceUrl,
  required Function(String) verifySuccess,
}) {
  Downloader(
    url: faceUrl,
    completed: (filePath) {
      Permission.camera.request().isGranted.then((permission) {
        if (permission) {
          // livenFaceVerify(
          //   templateFacePath: filePath,
          //   verifySuccess: (u8l) => verifySuccess.call(u8l.toBase64()),
          //   verifyError: (msg) => errorDialog(content: '人脸验证失败：$msg'),
          // );
          const MethodChannel(channelFaceVerification)
              .invokeMethod('StartDetect', filePath)
              .then(
                (v) => verifySuccess.call((v as Uint8List).toBase64()),
              )
              .catchError(
                (e) => errorDialog(
                  content: 'utils_face_verify_error'.trArgs([(e as PlatformException).message ?? '']),
                ),
              );
        } else {
          errorDialog(content: 'utils_camera_permission_missing'.tr);
        }
      });
    },
  );
}

//获取Sap供应商列表
Future<dynamic> getStorageLocationList(String factoryNumber) async {
  var response = await httpGet(
      method: webApiGetStorageLocationList,
      params: {'FactoryNumber': factoryNumber});
  if (response.resultCode == resultSuccess) {
    try {
      List<PickerItem> list = [];
      list.addAll(await compute(
        parseJsonToList,
        ParseJsonParams(
          response.data,
          LocationInfo.fromJson,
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

//根据userId获取负责部门列表
Future<dynamic> getResponsibleDepartmentList(int userID) async {
  var response = await httpGet(
      method: webApiGetResponsibleDepartmentList, params: {'UserID': userID});
  if (response.resultCode == resultSuccess) {
    try {
      List<PickerItem> list = [];
      list.addAll(await compute(
        parseJsonToList,
        ParseJsonParams(
          response.data,
          ResponsibleDepartmentInfo.fromJson,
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

void hidKeyboard() {
  FocusScope.of(Get.overlayContext!).requestFocus(FocusNode());
}

String textToKey(String text) {
  if (text.isEmpty) return 'empty';
  final bytes = utf8.encode(text);
  final digest = sha256.convert(bytes);
  return digest.toString();
}

/// 获取屏幕逻辑尺寸（考虑了设备像素比）
Size getScreenSize() {
  final view = WidgetsBinding.instance.platformDispatcher.implicitView;
  if (view != null) {
    final physicalSize = view.physicalSize;
    final devicePixelRatio = view.devicePixelRatio;
    return physicalSize / devicePixelRatio;
  } else {
    final physicalSize = View.of(Get.context!).physicalSize;
    final devicePixelRatio = View.of(Get.context!).devicePixelRatio;
    return physicalSize / devicePixelRatio;
  }
}

/// 获取屏幕宽度（逻辑像素）
double getScreenWidth() {
  return getScreenSize().width;
}

/// 获取屏幕高度（逻辑像素）
double getScreenHeight() {
  return getScreenSize().height;
}

/// 获取屏幕方向
Orientation getScreenOrientation() {
  final size = getScreenSize();
  return size.width > size.height
      ? Orientation.landscape
      : Orientation.portrait;
}

String getFileName(String url)=> url.substring(url.lastIndexOf('/') + 1);


String unicodeDecode(String string) {
  var str = string;
  final regex = RegExp(r'(\\u(\w{4}))');
  final matches = regex.allMatches(str);

  for (final match in matches) {
    final unicodeHex = match.group(2)!;
    final unicodeInt = int.parse(unicodeHex, radix: 16);
    final unicodeChar = String.fromCharCode(unicodeInt);
    str = str.replaceFirst(match.group(1)!, unicodeChar);
  }

  return str;
}

String getPrintTime({DateTime? time}) {
  DateTime now = time ?? DateTime.now();
  return '${now.year}.${now.month}.${now.day} ${now.hour}:${now.minute}';
}

Uint8List mergeUint8List(List<Uint8List> lists) {
  final buffer = BytesBuilder();
  for (var list in lists) {
    buffer.add(list);
  }
  return buffer.toBytes();
}

/// 删除文档目录下所有PDF文件
Future<Directory> deleteAllPdfFiles() async {
  final directory = await getApplicationDocumentsDirectory();
  try {
    final pdfFiles =
        directory.listSync().where((file) => file.path.endsWith('.pdf'));

    for (var file in pdfFiles) {
      if (file is File) {
        await file.delete();
        logger.i('Deleted PDF file: ${file.path}');
      }
    }
  } catch (e) {
    logger.e('Failed to delete PDF files: $e');
  }
  return directory;
}

Future<double> getAndroidXDpi() async =>
    await const MethodChannel(channelOther).invokeMethod('GetXDpi');

BaseUrl getMesBaseUrl() {
  var save = spGet(spSaveMesBaseUrl);
  if (save == null || save == '') {
    return BaseUrl.baseUrlMes;
  } else {
    return BaseUrl.values.firstWhere((v) => v.value == save);
  }
}

BaseUrl getSapBaseUrl() {
  var save = spGet(spSaveSapBaseUrl);
  if (save == null || save == '') {
    return BaseUrl.baseUrlSap;
  } else {
    return BaseUrl.values.firstWhere((v) => v.value == save);
  }
}

BaseUrl getSpringBootBaseUrl() {
  var save = spGet(spSaveSpringBootBaseUrl);
  if (save == null || save == '') {
    return BaseUrl.baseUrlSpringBoot;
  } else {
    return BaseUrl.values.firstWhere((v) => v.value == save);
  }
}

BaseUrl getWebBuilderBaseUrl() {
  var save = spGet(spSaveWebBuilderBaseUrl);
  if (save == null || save == '') {
    return BaseUrl.baseUrlWebBuilder;
  } else {
    return BaseUrl.values.firstWhere((v) => v.value == save);
  }
}

bool isPad([BuildContext? context]) =>
    context != null
        ? MediaQuery.of(context).size.width >= 600
        : Get.width >= 600;

Future<void> makePhoneCall(String phoneNumber) async {
  final Uri launchUri = Uri(
    scheme: 'tel',
    path: phoneNumber,
  );

  try {
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      Get.snackbar(
        'dialog_default_title_information'.tr,
        'attendance_dashboard_phone_call_failed'.tr,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.orange,
        colorText: Colors.white,
      );
    }
  } catch (e) {
    Get.snackbar(
      'dialog_default_title_error'.tr,
      'attendance_dashboard_phone_call_failed_with_code'.trArgs([e.toString()]),
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red,
      colorText: Colors.white,
    );
  }
}

Future<void> getDeviceInstalledAppsInfo({
  required Function(Map, List<Map>) callback,
}) async {
  if (GetPlatform.isAndroid) {
    var apps = await const MethodChannel(channelOther)
        .invokeMethod('GetInstalledApps');

    var deviceInf =
        await const MethodChannel(channelOther).invokeMethod('GetDeviceInfo');

    callback.call(deviceInf, apps.cast<Map>());
  }
}

Future<void> disableWebViewGpu() async {
  await const MethodChannel(channelOther).invokeMethod('disableHardwareAcceleration');
}

void upsertDeviceInfo(Map deviceInfo, List<Map> apps) {
  springBootPost(method: webApiUpsertDeviceInfo, body: {
    'empNumber': userInfo?.number,
    'empName': userInfo?.name,
    'deviceId': deviceInfo['deviceId'],
    'isHarmonyOs': deviceInfo['isHarmonyOS'],
    'brand': deviceInfo['brand'],
    'model': deviceInfo['model'],
    'osVersion': deviceInfo['version'],
    'sdkVersion': deviceInfo['sdkInt'],
    'installedApps': jsonEncode(apps),
  }).then((response) {
    logger.f(response.message);
  });
}
//获取验证码
String getDebugVCode() {
  var date = DateTime.now();
  var now = '${date.year.toString().substring(2, 4)}'
      '${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}';
  var vCode = '';
  for (var i = now.length; i > 0; i--) {
    vCode += now.substring(i - 1, i);
  }
  return vCode;
}
String orderType(String factory,String orderType) {
  switch(orderType){
    case '0':
      return '$factory Orig';
    case '1':
      return '$factory Supp';
    case '2':
      return '$factory Pre-s';
    default:
      return '$factory Error';
  }
}
int getLanguageCode() {
  final code = Get.locale?.languageCode ?? language;
  return switch (code) {
    'zh' => 1001,
    'en' => 1004,
    'id' => 1007,
    'my' => 1008,
    _ => 1001,
  };
}
