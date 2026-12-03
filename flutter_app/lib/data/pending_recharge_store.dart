// 待核对充值订单的本地记录。
//
// 原 WalletActivity 只用 onSaveInstanceState 保存 pendingRechargeOrderId；Flutter 没有
// 等价恢复机制，这里用独立的 shared_preferences 键（不改任何旧 Kotlin 键）保留同一行为：
// 支付返回但核对失败/进程被回收后，仍能点「查询本次充值结果」。
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PendingRechargeStore {
  static const String keyPrefix = 'flutter.wallet.pending_recharge.';

  String _key(String accountId) => '$keyPrefix$accountId';

  Future<String?> read(String accountId) async {
    if (accountId.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getString(_key(accountId));
      return (value == null || value.isEmpty) ? null : value;
    } catch (_) {
      // 插件不可用（如纯 widget 测试）时按“无待核对订单”处理，不阻塞钱包加载。
      return null;
    }
  }

  Future<void> write(String accountId, String orderId) async {
    if (accountId.isEmpty || orderId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(accountId), orderId);
    } catch (_) {
      // 仅影响进程重启后的恢复，不阻塞充值流程。
    }
  }

  Future<void> clear(String accountId) async {
    if (accountId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key(accountId));
    } catch (_) {
      // 忽略。
    }
  }
}

final pendingRechargeStoreProvider = Provider<PendingRechargeStore>(
  (ref) => PendingRechargeStore(),
);
