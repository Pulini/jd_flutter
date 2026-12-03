import 'package:flutter/material.dart';
import 'package:flutter_auto_size_text/flutter_auto_size_text.dart';

/// 按钮在“组合按钮”中的位置，用于自动计算圆角与外边距
enum Combination {
  /// 组合中的最左侧按钮：左上、左下圆角
  left,

  /// 组合中的中间按钮：无圆角
  middle,

  /// 组合中的最右侧按钮：右上、右下圆角
  right,

  /// 独立按钮：四角全圆角
  intact,
}

/// 自定义文本按钮（带防抖、可选图标、支持长按、支持组合排列）
///
/// 使用说明：
/// - 点击在 [debounceDuration] 毫秒内会被忽略，避免重复提交；
/// - 与相邻按钮拼接成一组时，通过 [combination] 指定位置即可自动处理圆角与间距；
/// - [icon] 不为空时图标与文字同行显示，否则文字自动缩放单行显示。
///
/// 示例：
/// ```dart
/// CombinationButton(
///   text: '提交',
///   icon: const Icon(Icons.send, size: 16),
///   click: () => logic.submit(),
/// )
/// ```
class CombinationButton extends StatefulWidget {
  /// 按钮在组合中的位置，决定圆角与内边距
  final Combination combination;

  /// 可用状态下的背景色
  final Color backgroundColor;

  /// 可用状态下的文字/图标颜色
  final Color foregroundColor;

  /// 是否可用，false 时置灰且不响应点击，默认 true
  final bool isEnabled;

  /// 是否应用组合内边距，false 时内边距为 0，默认 true
  final bool hasPadding;

  /// 按钮文字
  final String text;

  /// 可选图标，显示在文字左侧
  final Widget? icon;

  /// 点击回调
  final Function() click;

  /// 长按回调，为空时长按无响应
  final Function()? longClick;

  /// 点击防抖间隔（毫秒），默认 1000
  final int debounceDuration;

  /// 创建自定义按钮
  const CombinationButton({
    super.key,
    required this.text,
    required this.click,
    this.longClick,
    this.icon,
    this.combination = Combination.intact,
    this.backgroundColor = Colors.blue,
    this.foregroundColor = Colors.white,
    this.isEnabled = true,
    this.hasPadding = true,
    this.debounceDuration =1000,
  });

  @override
  State<CombinationButton> createState() => _CombinationButtonState();
}

class _CombinationButtonState extends State<CombinationButton> {
  DateTime _lastClickTime = DateTime(2000);

  EdgeInsets getPadding() {
    EdgeInsets padding;
    switch (widget.combination) {
      case Combination.left:
        padding = const EdgeInsets.only(left: 4, top: 4, right: 1, bottom: 4);
        break;
      case Combination.middle:
        padding = const EdgeInsets.only(left: 1, top: 4, right: 1, bottom: 4);
        break;
      case Combination.right:
        padding = const EdgeInsets.only(left: 1, top: 4, right: 4, bottom: 4);
        break;
      default:
        padding = const EdgeInsets.all(4);
        break;
    }
    return padding;
  }

  BorderRadius getRadius() {
    BorderRadius borderRadius;
    switch (widget.combination) {
      case Combination.left:
        borderRadius = const BorderRadius.only(
          topLeft: Radius.circular(20),
          bottomLeft: Radius.circular(20),
        );
        break;
      case Combination.middle:
        borderRadius = const BorderRadius.all(Radius.zero);
        break;
      case Combination.right:
        borderRadius = const BorderRadius.only(
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
        );
        break;
      default:
        borderRadius = const BorderRadius.all(Radius.circular(20));
        break;
    }
    return borderRadius;
  }

  @override
  Widget build(BuildContext context) {
    var textStyle = TextStyle(
      color:
          widget.isEnabled == true ? widget.foregroundColor : Colors.grey.shade800,
    );
    return Container(
      height: 40,
      padding: widget.hasPadding ? getPadding() : const EdgeInsets.all(0),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          overlayColor: Colors.black87,
          padding: const EdgeInsets.only(left: 8, right: 8),
          backgroundColor:
              widget.isEnabled == true ? widget.backgroundColor : Colors.grey,
          shape: RoundedRectangleBorder(
            borderRadius: getRadius(),
          ),
        ),
        onPressed: () {
          if (widget.isEnabled == true) {
            var now = DateTime.now();
            if (now.difference(_lastClickTime).inMilliseconds <
                widget.debounceDuration) {
              return;
            }
            _lastClickTime = now;
            widget.click.call();
          }
        },
        onLongPress: ()=>widget.longClick?.call(),
        child: widget.icon != null
            ? Text.rich(
                TextSpan(
                  style: textStyle,
                  children: [
                    WidgetSpan(
                      child: widget.icon!,
                      alignment: PlaceholderAlignment.middle,
                    ),
                    TextSpan(text: ' ${widget.text}'),
                  ],
                ),
              )
            : AutoSizeText(
                widget.text,
                style: textStyle,
                maxLines: 1,
                minFontSize: 8,
                maxFontSize: 18,
              ),
      ),
    );
  }
}
