// 我的页 view-model：账号列表 / 当前账号 / 切换 / 删除 / 登录状态 / 水量设置摘要。
//
// 账号、token、登录规则全部在原生 AccountStore / LoginStatusStore；本类只经 repository 调用，
// 并在账号变化后 bump [accountRevisionProvider]，让首页重新拉取同一账号的数据。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayu_zhishui/data/account_revision.dart';
import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/me/me_state.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';

final meControllerProvider = NotifierProvider<MeController, MeState>(
  MeController.new,
);

class MeController extends Notifier<MeState> {
  StreamSubscription<List<AccountLoginStatus>>? _statusSubscription;
  Timer? _statusDebounce;
  Future<void>? _inFlight;
  bool _started = false;
  bool _statusesRequested = false;
  final Set<String> _autoChecking = {};
  int _statusGeneration = 0;

  @override
  MeState build() {
    final repository = ref.watch(loginStatusRepositoryProvider);
    _statusSubscription = repository.watch().listen(
      (_) => _onStatusesChanged(),
      onError: (Object _) {},
    );
    ref.onDispose(() {
      _statusSubscription?.cancel();
      _statusSubscription = null;
      _statusDebounce?.cancel();
      _statusDebounce = null;
    });
    return const MeState();
  }

  /// 首次进入我的页时调用；重复调用不会重复加载。
  void ensureLoaded() {
    if (_started) return;
    _started = true;
    scheduleMicrotask(() => unawaited(load()));
  }

  Future<void> load({bool checkStatuses = true}) =>
      _run(initial: true, checkStatuses: checkStatuses);

  Future<void> refresh() {
    // 下拉刷新只重读账号列表，不重新发起登录状态探测：
    // 状态探测是网络请求，瞬时失败会把「有效」显示成「已失效」；状态只在首次加载、
    // 登录/切换/删除后以及用户点「检查登录状态」时刷新。
    return _run(initial: false, checkStatuses: false);
  }

  /// 登录 / 切换 / 删除账号后重新读取账号列表。
  Future<void> reloadForAccountChange() {
    _statusesRequested = false;
    return _run(initial: false, checkStatuses: true);
  }

  Future<void> reloadWaterUsage() async {
    final result = await ref
        .read(settingsRepositoryProvider)
        .readWaterUsageSettings();
    if (!ref.mounted) return;
    final value = result.valueOrNull;
    if (value != null) state = state.copyWith(waterUsage: value);
  }

  /// 从「自动任务」页返回后刷新设置分组摘要。
  Future<void> reloadAutoTask() async {
    final result = await ref
        .read(settingsRepositoryProvider)
        .readAutoTaskSettings();
    if (!ref.mounted) return;
    final value = result.valueOrNull;
    if (value != null) state = state.copyWith(autoTask: value);
  }

  Future<MeActionResult> switchAccount(AccountSummary account) async {
    if (state.busyAccountId != null || account.isCurrent) {
      return const MeActionResult();
    }
    state = state.copyWith(busyAccountId: account.accountId, clearError: true);
    final result = await ref
        .read(accountRepositoryProvider)
        .setCurrentAccount(account.accountId);
    if (!ref.mounted) return const MeActionResult();
    if (result case Err(:final error)) {
      state = state.copyWith(clearBusy: true);
      return MeActionResult(
        message: '${MeStrings.accountSwitchFailed}${error.message}',
        isError: true,
      );
    }
    await _run(initial: false, checkStatuses: false, force: true);
    if (!ref.mounted) return const MeActionResult();
    state = state.copyWith(clearBusy: true);
    ref.read(accountRevisionProvider.notifier).bump();
    return const MeActionResult(message: MeStrings.accountSwitched);
  }

  Future<MeActionResult> deleteAccount(AccountSummary account) async {
    if (state.busyAccountId != null) return const MeActionResult();
    state = state.copyWith(busyAccountId: account.accountId, clearError: true);
    final result = await ref
        .read(accountRepositoryProvider)
        .deleteAccount(account.accountId);
    if (!ref.mounted) return const MeActionResult();
    if (result case Err(:final error)) {
      state = state.copyWith(clearBusy: true);
      return MeActionResult(
        message: '${MeStrings.accountDeleteFailed}${error.message}',
        isError: true,
      );
    }
    await _run(initial: false, checkStatuses: false, force: true);
    if (!ref.mounted) return const MeActionResult();
    state = state.copyWith(clearBusy: true);
    ref.read(accountRevisionProvider.notifier).bump();
    return const MeActionResult(message: MeStrings.accountDeleted);
  }

  Future<MeActionResult> checkLoginStatus(String accountId) async {
    if (state.checkingIds.contains(accountId)) return const MeActionResult();
    state = state.copyWith(
      checkingIds: {...state.checkingIds, accountId},
      clearError: true,
    );
    final result = await ref
        .read(accountRepositoryProvider)
        .checkLoginStatus(accountId);
    if (!ref.mounted) return const MeActionResult();
    state = state.copyWith(
      checkingIds: {...state.checkingIds}..remove(accountId),
    );
    if (result case Err(:final error)) {
      return MeActionResult(
        message: '${MeStrings.accountCheckFailed}${error.message}',
        isError: true,
      );
    }
    return const MeActionResult();
  }

  /// 复制登录凭据：界面只有一个入口，原生仍按通道参数区分（此处固定 app 通道）。
  Future<MeActionResult> copyToken(String accountId) async {
    final result = await ref
        .read(accountRepositoryProvider)
        .copyTokenToClipboard(accountId, true);
    if (!ref.mounted) return const MeActionResult();
    if (result case Err(:final error)) {
      return MeActionResult(
        message: '${MeStrings.accountCopyFailed}${error.message}',
        isError: true,
      );
    }
    return const MeActionResult(message: MeStrings.accountCopied);
  }

  /// 清除历史 1,5 积分凭据；不动 appToken、设备与钱包。
  Future<MeActionResult> clearLegacyPointsToken(String accountId) async {
    final result = await ref
        .read(accountRepositoryProvider)
        .clearLegacyPointsToken(accountId);
    if (!ref.mounted) return const MeActionResult();
    if (result case Err(:final error)) {
      return MeActionResult(
        message: '${MeStrings.accountClearLegacyPointsFailed}${error.message}',
        isError: true,
      );
    }
    await _run(initial: false, checkStatuses: false, force: true);
    if (!ref.mounted) return const MeActionResult();
    ref.read(accountRevisionProvider.notifier).bump();
    return const MeActionResult(message: MeStrings.accountClearLegacyPointsDone);
  }

  // ============================ 内部 ============================

  Future<void> _run({
    required bool initial,
    required bool checkStatuses,
    bool force = false,
  }) async {
    final running = _inFlight;
    if (running != null) {
      if (!force) return running;
      await running;
    }
    final future = _execute(
      initial: initial,
      checkStatuses: checkStatuses,
    ).whenComplete(() => _inFlight = null);
    _inFlight = future;
    return future;
  }

  Future<void> _execute({
    required bool initial,
    required bool checkStatuses,
  }) async {
    if (initial && !state.hasAccounts && state.status != MeStatus.loading) {
      state = state.copyWith(status: MeStatus.loading, clearError: true);
    }
    final result = await _fetch();
    if (!ref.mounted) return;
    switch (result) {
      case Ok(:final value):
        _applyData(value, checkStatuses: checkStatuses);
      case Err(:final error):
        _applyError(error);
    }
  }

  Future<Result<_MeData>> _fetch() async {
    final accountsResult = await ref
        .read(accountRepositoryProvider)
        .listAccounts();
    if (accountsResult case Err(:final error)) {
      return Err<_MeData>(error);
    }
    final accounts = (accountsResult as Ok<List<AccountSummary>>).value;
    // 水量/自动任务设置只影响设置分组摘要，读取失败不阻断账号列表。
    final waterResult = await ref
        .read(settingsRepositoryProvider)
        .readWaterUsageSettings();
    final autoTaskResult = await ref
        .read(settingsRepositoryProvider)
        .readAutoTaskSettings();
    return Ok<_MeData>(
      _MeData(
        accounts: accounts,
        waterUsage: waterResult.valueOrNull,
        autoTask: autoTaskResult.valueOrNull,
      ),
    );
  }

  void _applyData(_MeData data, {required bool checkStatuses}) {
    state = state.copyWith(
      status: data.accounts.isEmpty ? MeStatus.empty : MeStatus.data,
      accounts: data.accounts,
      waterUsage: data.waterUsage ?? state.waterUsage,
      autoTask: data.autoTask ?? state.autoTask,
      clearError: true,
    );
    if (checkStatuses) _ensureStatusChecks(data.accounts);
  }

  void _applyError(AppError error) {
    if (state.hasAccounts) {
      // 保留已有账号，页面顶部提示可重试。
      state = state.copyWith(error: error);
      return;
    }
    state = state.copyWith(status: MeStatus.error, error: error);
  }

  /// 首次加载 / 登录后触发一次原生登录状态检查；结果经事件流回到本类。
  void _ensureStatusChecks(List<AccountSummary> accounts) {
    if (_statusesRequested || accounts.isEmpty) return;
    _statusesRequested = true;
    final repository = ref.read(accountRepositoryProvider);
    for (final account in accounts) {
      if (!_autoChecking.add(account.accountId)) continue;
      unawaited(
        repository
            .checkLoginStatus(account.accountId)
            .whenComplete(() => _autoChecking.remove(account.accountId)),
      );
    }
  }

  void _onStatusesChanged() {
    // 一次批量检查会连续推送多次状态，合并成一次账号列表刷新。
    final generation = ++_statusGeneration;
    _statusDebounce?.cancel();
    _statusDebounce = Timer(const Duration(milliseconds: 120), () {
      if (!ref.mounted || generation != _statusGeneration) return;
      unawaited(_run(initial: false, checkStatuses: false));
    });
  }
}

class _MeData {
  const _MeData({required this.accounts, this.waterUsage, this.autoTask});

  final List<AccountSummary> accounts;
  final WaterUsageSettingsData? waterUsage;
  final AutoTaskSettingsData? autoTask;
}
