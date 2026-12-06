// 跨天检测：应用启动/回前台时比较本机日期，跨天则刷新“今日积分/额度/统计”。
//
// 只用一个新 SharedPreferences 键，不读写旧 Kotlin 键；没有定时器，不在静止页面轮询。
// 运行记录本身跨天保留（带日期），这里只负责让“今日”口径重新向服务端拉取。
import 'package:shared_preferences/shared_preferences.dart';

abstract final class DayChangeStore {
  static const String _key = 'flutter.last_active_day';

  /// 返回是否跨天；首次使用只记录当天，不触发刷新。
  static Future<bool> hasDayChanged({DateTime? now}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final today = _dayKey(now ?? DateTime.now());
      final last = prefs.getString(_key);
      if (last == today) return false;
      await prefs.setString(_key, today);
      return last != null;
    } catch (_) {
      // 存储不可用不应阻断启动；退化为“不刷新”，下次启动再试。
      return false;
    }
  }

  static String _dayKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
