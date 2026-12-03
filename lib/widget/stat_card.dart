import 'package:flutter/material.dart';
import 'ring_progress.dart';

/// 数据统计卡片（左侧文字指标 + 右侧可选圆环进度）
///
/// 使用说明：
/// - 左侧固定展示「标题 / 主数值 / 副标题」三行；
/// - [rate] 不为 null 时在右侧追加一个 [RingProgress] 圆环，[rateLabel]、[rateSub] 用于圆环内文字与下方小字；
/// - 卡片自带蓝色渐变背景，直接放入列表或栅格中使用。
///
/// 示例：
/// ```dart
/// StatCard(
///   label: '今日产量',
///   value: '1234',
///   sub: '单位：件',
///   rate: 0.8,
///   rateLabel: '80%',
///   rateSub: '完成率',
/// )
/// ```
class StatCard extends StatelessWidget {
  /// 卡片标题（左上角小字）
  final String label;

  /// 主数值（大字显示）
  final String value;

  /// 副标题（主数值下方说明文字）
  final String sub;

  /// 右侧圆环进度值（0.0 ~ 1.0），为 null 时不显示圆环
  final double? rate;

  /// 圆环内文字，如 "80%"
  final String rateLabel;

  /// 圆环下方说明文字，如 "完成率"
  final String rateSub;

  /// 主数值颜色，默认 [Color(0xFF0277BD)]
  final Color? valueColor;

  /// 创建统计卡片
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.sub,
    this.rate,
    this.rateLabel = '',
    this.rateSub = '',
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE3F2FD), Color(0xFF90CAF9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF81D4FA).withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border:
            Border.all(color: const Color(0xFF039BE5).withValues(alpha: 0.2)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    style: TextStyle(
                      fontSize: 14,
                      color: const Color(0xFF0277BD).withValues(alpha: 0.8),
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.2,
                    )),
                const SizedBox(height: 4),
                Text(value,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: valueColor ?? const Color(0xFF0277BD),
                      letterSpacing: -0.3,
                      height: 1.15,
                    )),
                const SizedBox(height: 3),
                Text(sub,
                    style: TextStyle(
                      fontSize: 13,
                      color: const Color(0xFF0277BD).withValues(alpha: 0.5),
                    )),
              ],
            ),
          ),
          if (rate != null) ...[
            const SizedBox(width: 10),
            RingProgress(
              value: rate!,
              label: rateLabel,
              subLabel: rateSub,
              size: 60,
              strokeWidth: 8,
              trackColor:  const Color(0xFF0277BD).withValues(alpha: 0.12),
              progressColor: const Color(0xFF039BE5),
              centerTextColor: const Color(0xFF039BE5),
              subTextColor: const Color(0xFF607D8B),
            ),
          ],
        ],
      ),
    );
  }
}
