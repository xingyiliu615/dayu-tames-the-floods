// 原生入口（通知 / 快捷设置磁贴 / 桌面小部件点击）到 Flutter 页面的路由模型。
//
// 会话 8：Kotlin 侧（AppNotifications / WaterTileService / WaterWidgetProvider）只把
// 「路由参数」放进 Intent，页面映射、未知路由兜底与提示都在 Dart 侧完成。
import 'package:flutter/foundation.dart';

/// 原生入口可落到的外壳页签。
enum NativeEntryTarget { home, tasks, me }

/// 路由名与 Kotlin `NativeRoutes` 保持一致。
abstract final class NativeRouteNames {
  static const String home = 'home';
  static const String tasks = 'tasks';
  static const String me = 'me';
}

@immutable
class NativeEntry {
  const NativeEntry({required this.target, this.waterRecovery = false});

  /// 目标页签；路由缺失/未知时按 [NativeEntryTarget.home] 兜底。
  final NativeEntryTarget target;

  /// 旧 ConfigActivity 的「打开原因水恢复」标记：落地后提示出水失败原因。
  final bool waterRecovery;

  /// 解析 Kotlin 传来的 Map；非 Map 返回 null（忽略异常载荷）。
  static NativeEntry? fromMap(Object? raw) {
    if (raw is! Map) return null;
    return NativeEntry(
      target: targetOf(raw['route']),
      waterRecovery: raw['waterRecovery'] == true,
    );
  }

  /// 未知或缺失路由一律兜底首页（AGENTS：点击不得落到不存在的页面）。
  static NativeEntryTarget targetOf(Object? route) {
    return switch (route) {
      NativeRouteNames.tasks => NativeEntryTarget.tasks,
      NativeRouteNames.me => NativeEntryTarget.me,
      _ => NativeEntryTarget.home,
    };
  }
}
