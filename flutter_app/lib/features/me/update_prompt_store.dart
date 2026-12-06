// 自动更新提示的本地节流：用户点「稍后」后 24 小时内不再自动弹出。
//
// 检查本身仍可继续（便于「我的 → 应用更新」显示最新状态），只抑制打扰性的弹窗。
// 只使用新的 Flutter 键，不读写旧 Kotlin SharedPreferences 键。
import 'package:shared_preferences/shared_preferences.dart';

abstract final class UpdatePromptStore {
  static const String _key = 'flutter.update.prompt_suppressed_until';
  static const Duration _cooldown = Duration(days: 1);

  static Future<bool> shouldPrompt({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final until = prefs.getInt(_key);
    if (until == null) return true;
    final current = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return current >= until;
  }

  static Future<void> suppressForDay({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _key,
      (now ?? DateTime.now()).add(_cooldown).millisecondsSinceEpoch,
    );
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
