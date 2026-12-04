// 积分未开通提示的本地节流：每个账号 7 天内最多自动弹一次；用户仍可从首页卡片重新打开。
//
// 只使用新的 Flutter 键，不读写任何旧 Kotlin SharedPreferences 键。
import 'package:shared_preferences/shared_preferences.dart';

abstract final class PointsPromptStore {
  static const String _prefix = 'flutter.points.prompt.';
  static const Duration _cooldown = Duration(days: 7);

  static Future<bool> shouldPrompt(String accountId) async {
    if (accountId.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt('$_prefix$accountId');
    if (last == null) return true;
    final age = DateTime.now().millisecondsSinceEpoch - last;
    return age >= _cooldown.inMilliseconds;
  }

  static Future<void> dismiss(String accountId) async {
    if (accountId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      '$_prefix$accountId',
      DateTime.now().millisecondsSinceEpoch,
    );
  }
}
