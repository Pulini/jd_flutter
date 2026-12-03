import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// 屏幕尺寸适配控件：按父容器可用宽度切换到不同布局
///
/// 使用说明（以 `constraints.maxWidth` 判断，先命中先返回）：
/// - `> 768`：使用 [largeScreen]（大屏/平板横屏）；
/// - `425 ~ 768`：使用 [mediumScreen]（中屏）；
/// - `<= 425`：使用 [smallScreen]（手机）。
///
/// 注意：768 与 1200 之间存在判断重叠，实际大屏分支优先，传入时按上述顺序使用即可。
///
/// 示例：
/// ```dart
/// ResponsiveWidget(
///   largeScreen: const TwoColumnLayout(),
///   mediumScreen: const OneColumnLayout(),
///   smallScreen: const CompactLayout(),
/// )
/// ```
class ResponsiveWidget extends StatelessWidget {
  /// 大屏（宽度 > 768）布局
  final Widget largeScreen;

  /// 中屏（425 < 宽度 <= 768）布局
  final Widget mediumScreen;

  /// 小屏（宽度 <= 425）布局
  final Widget smallScreen;

  /// 创建屏幕适配控件
  const ResponsiveWidget({
    super.key,
    required this.largeScreen,
    required this.mediumScreen,
    required this.smallScreen,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 768) {
          return largeScreen;
        } else if (constraints.maxWidth < 1200 && constraints.maxWidth > 425) {
          return mediumScreen;
        } else {
          return smallScreen;
        }
      },
    );
  }
}
