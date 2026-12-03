import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:jd_flutter/widget/custom_widget.dart';
import 'package:jd_flutter/widget/dialogs.dart';
import 'message_center_logic.dart';
import 'message_center_state.dart';

/// 消息中心页（无参数）：展示系统/业务消息列表
///
/// 使用说明：
/// - 作为独立路由打开：`Get.to(() => const MessageCenterPage())`；
/// - 数据由 `MessageCenterLogic`/`MessageCenterState` 提供，支持下拉刷新与分页加载；
/// - 点击消息按 `MessageInfo` 中的类型跳转对应业务页面（若有）。
class MessageCenterPage extends StatefulWidget {
  /// 创建消息中心页
  const MessageCenterPage({super.key});

  @override
  State<MessageCenterPage> createState() => _MessageCenterPageState();
}

/// 消息中心页状态：加载消息列表、已读标记与分页刷新
class _MessageCenterPageState extends State<MessageCenterPage> {
  final MessageCenterLogic logic = Get.put(MessageCenterLogic());
  final MessageCenterState state = Get.find<MessageCenterLogic>().state;

  @override
  Widget build(BuildContext context) {
    return pageBody(
      title: 'message_center_title'.tr,
      actions: [
        IconButton(
          icon: const Icon(
            Icons.cleaning_services,
            color: Colors.red,
          ),
          onPressed: () => askDialog(
            content: 'message_center_clear_all_confirm'.tr,
            confirm: () => logic.cleanMessage(),
          ),
        ),
      ],
      body: Obx(() => ListView.builder(
            padding: const EdgeInsets.all(5),
            itemCount: state.messageList.length,
            itemBuilder: (c, i) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.all(
                  Radius.circular(10),
                ),
                border: Border.all(
                  color: Colors.grey,
                  width: 2,
                ),
              ),
              child: ListTile(
                title: Text(state.messageList[i].message ?? ''),
                subtitle: Text(state.messageList[i].getPushTime()),
                trailing: IconButton(
                  onPressed: () => askDialog(
                    content: 'message_center_delete_confirm'.tr,
                    confirm: () => logic.deleteItem(i),
                  ),
                  icon: const Icon(
                    Icons.delete_forever,
                    color: Colors.red,
                  ),
                ),
              ),
            ),
          )),
    );
  }

  @override
  void dispose() {
    Get.delete<MessageCenterLogic>();
    super.dispose();
  }
}
