// F4：触觉反馈 token。
//
// 只做「轻触觉」，不自定义强度：`HapticFeedback` 走平台通道，系统关闭触觉
// （或设备无马达）时由平台自行忽略，无需也不应额外读取系统设置
// （Flutter 没有跨平台查询触觉开关的 API，见 docs/PROGRESS.md F3 风险 5）。
import 'package:flutter/services.dart';

abstract final class AppHaptics {
  /// 选择类操作：切换页签、切换当前账号。
  static Future<void> selection() => HapticFeedback.selectionClick();

  /// 成功：设备启动成功、任务提交成功。
  static Future<void> success() => HapticFeedback.lightImpact();

  /// 失败：启动/停止失败或超时（与成功同一强度，避免「惩罚感」）。
  static Future<void> failure() => HapticFeedback.lightImpact();
}
