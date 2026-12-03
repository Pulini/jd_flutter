import 'dart:async';
import 'dart:ui';

/// 全局单例一次性定时器（同一时刻只维护一个 Timer）
///
/// 使用说明：
/// - 通过 `GlobalTimer()` 获取唯一实例；
/// - 再次调用 [startTimer] 会先取消上一个未结束的定时任务，适合“延时刷新/延时提交”场景；
/// - 任务触发后自动释放，不需要手动 [stopTimer]；
/// - 可跨页面共享，避免每个页面各建一个 Timer。
///
/// 示例：
/// ```dart
/// GlobalTimer().startTimer(
///   delay: const Duration(seconds: 3),
///   action: () => logic.refresh(),
/// );
/// ```
class GlobalTimer {
  static final GlobalTimer _instance = GlobalTimer._internal();
  Timer? _timer;

  /// 获取全局唯一实例
  factory GlobalTimer() {
    return _instance;
  }

  GlobalTimer._internal();

  /// 开始（或重新开始）计时
  ///
  /// [delay] 延时时间；[action] 到时执行的回调，执行后自动释放定时器。
  void startTimer({
    required Duration delay,
    required VoidCallback action,
  }) {
    _timer?.cancel(); // 取消之前的计时器（如果存在）
    _timer = Timer(delay, () {
      action();
      // 计时器执行完成后释放资源
      _timer?.cancel();
      _timer = null;
    });
  }

  /// 暂停（取消）当前计时，取消后本次延时任务不会再执行
  void pauseTimer() {
    if (_timer?.isActive ?? false) {
      _timer?.cancel();
    }
  }

  /// 重新计时：先取消当前任务，再以 [delay] 重新开始，到时执行 [action]
  void resumeTimer({
    required Duration delay,
    required VoidCallback action,
  }) {
    pauseTimer(); // 先暂停计时器
    startTimer(delay: delay, action: action); // 重新开始计时器
  }

  /// 停止并释放当前计时器
  void stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  /// 当前是否有未结束的计时任务
  bool isTimerActive() {
    return _timer?.isActive ?? false;
  }
}