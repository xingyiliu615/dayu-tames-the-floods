// 启动门禁状态：读取本机同意记录，决定展示「使用须知」「欢迎/登录引导」还是进入应用。
//
// 关键约束：只有 `LegalGate.agreed` 时才会构建 AppShell；因此「未同意」时不会有任何
// 页面 provider 被创建，也就不会发起网络请求（更新检查、账号状态检查、设备同步等）。
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayu_zhishui/features/legal/consent_store.dart';
import 'package:dayu_zhishui/theme/theme_controller.dart';

/// 启动阶段：读取同意记录 → （未同意）使用须知 → （已同意）欢迎页或应用。
enum LegalStage { loading, notice, welcome, agreed }

final consentStoreProvider = Provider<ConsentStore>(
  (ref) => ConsentStore(ref.watch(sharedPreferencesProvider)),
);

/// 可注入的时钟，便于测试同意时间。
final legalClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final legalGateProvider = NotifierProvider<LegalGate, LegalGateState>(
  LegalGate.new,
);

class LegalGateState {
  const LegalGateState({
    required this.stage,
    this.consent,
    this.canWithdraw = false,
  });

  /// 初始状态：同步读取本机记录（main 已提前加载 shared_preferences）。
  factory LegalGateState.initial(ConsentStore store) {
    final consent = store.read();
    if (consent != null && consent.isCurrent) {
      return LegalGateState(
        stage: LegalStage.agreed,
        consent: consent,
        canWithdraw: true,
      );
    }
    return LegalGateState(stage: LegalStage.notice, consent: consent);
  }

  final LegalStage stage;

  /// 已保存的同意记录（含旧版本记录，用于「关于」页展示）。
  final LegalConsent? consent;

  /// 是否允许从「关于」页撤回同意：本次运行已经同意过，或本机已有有效的同意记录
  /// （例如上次启动已同意的老用户）。欢迎页/使用须知页阶段不允许撤回。
  final bool canWithdraw;

  /// 是否处于「未同意」状态：启动门禁不构建应用外壳。
  bool get blocked => stage == LegalStage.notice || stage == LegalStage.welcome;
}

class LegalGate extends Notifier<LegalGateState> {
  @override
  LegalGateState build() =>
      LegalGateState.initial(ref.watch(consentStoreProvider));

  /// 使用须知页点「同意并继续」：写入版本与时间，进入欢迎/登录引导。
  Future<void> agreeOnNotice() async {
    final record = await ref
        .read(consentStoreProvider)
        .agree(ref.read(legalClockProvider)());
    if (!ref.mounted) return;
    state = LegalGateState(
      stage: LegalStage.welcome,
      consent: record,
      canWithdraw: true,
    );
  }

  /// 欢迎页「暂不登录，先看看」或登录成功：进入应用外壳。
  void enterApp() {
    if (state.stage != LegalStage.welcome) return;
    state = LegalGateState(
      stage: LegalStage.agreed,
      consent: state.consent,
      canWithdraw: true,
    );
  }

  /// 撤回同意：清除本地记录。退出应用由调用方（窗口层）执行。
  Future<void> withdraw() async {
    await ref.read(consentStoreProvider).clear();
    if (!ref.mounted) return;
    state = const LegalGateState(stage: LegalStage.notice);
  }
}
