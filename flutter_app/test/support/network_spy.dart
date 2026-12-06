// 记录网络调用次数的仓库装饰器：用于断言「同意前网络调用为零」。
//
// 只统计真正会联网的通道（与原 Kotlin 侧实现在同一组方法上打点），
// 不统计纯本地读取（如 appVersion）或事件订阅。
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/repositories/account_repository.dart';
import 'package:dayu_zhishui/data/repositories/device_repository.dart';
import 'package:dayu_zhishui/data/repositories/device_state_repository.dart';
import 'package:dayu_zhishui/data/repositories/login_repository.dart';
import 'package:dayu_zhishui/data/repositories/login_status_repository.dart';
import 'package:dayu_zhishui/data/repositories/scan_repository.dart';
import 'package:dayu_zhishui/data/repositories/score_repository.dart';
import 'package:dayu_zhishui/data/repositories/settings_repository.dart';
import 'package:dayu_zhishui/data/repositories/stats_repository.dart';
import 'package:dayu_zhishui/data/repositories/task_repository.dart';
import 'package:dayu_zhishui/data/repositories/task_run_repository.dart';
import 'package:dayu_zhishui/data/repositories/update_repository.dart';
import 'package:dayu_zhishui/data/repositories/wallet_repository.dart';
import 'package:dayu_zhishui/data/result.dart';

/// 一次被记录的网络调用。
class NetworkCall {
  const NetworkCall(this.method);

  final String method;

  @override
  String toString() => method;
}

class NetworkSpy {
  final List<NetworkCall> calls = <NetworkCall>[];

  void record(String method) => calls.add(NetworkCall(method));

  /// 非空的调用名列表，失败断言时直接打印。
  List<String> get names => calls.map((call) => call.method).toList();
}

/// 需要联网的调用名（用于断言与说明）。
const List<String> networkMethodNames = <String>[
  'login.loadCaptcha',
  'login.sendSms',
  'login.login',
  'account.dashboardSummary',
  'account.checkLoginStatus',
  'device.syncFavoriteDevices',
  'device.removeDevice',
  'device.startDevice',
  'device.stopDevice',
  'wallet.loadWallets',
  'wallet.loadRechargeProducts',
  'wallet.loadAvailableScore',
  'wallet.loadExchangeOptions',
  'wallet.exchangeScore',
  'wallet.startRecharge',
  'wallet.checkRecharge',
  'score.loadScoreOverview',
  'task.startTasks',
  'stats.refreshRecentWaterBills',
  'stats.loadBills',
  'stats.loadBillPayment',
  'update.checkUpdate',
  'update.checkUpdateIfDue',
];

/// 账号仓库装饰器；可把 [dashboardSummary] 替换成「未登录」的空摘要，
/// 用来模拟用户跳过登录后进入的首页。
class SpyAccountRepository implements AccountRepository {
  SpyAccountRepository(this._inner, this._spy, {this.dashboardOverride});

  final AccountRepository _inner;
  final NetworkSpy _spy;
  final DashboardSummary? dashboardOverride;

  @override
  Future<Result<List<AccountSummary>>> listAccounts() => _inner.listAccounts();

  @override
  Future<Result<DashboardSummary>> dashboardSummary() {
    _spy.record('account.dashboardSummary');
    final override = dashboardOverride;
    if (override != null) {
      return Future<Result<DashboardSummary>>.value(Ok(override));
    }
    return _inner.dashboardSummary();
  }

  @override
  Future<Result<void>> setCurrentAccount(String accountId) =>
      _inner.setCurrentAccount(accountId);

  @override
  Future<Result<void>> checkLoginStatus(String accountId) {
    _spy.record('account.checkLoginStatus');
    return _inner.checkLoginStatus(accountId);
  }

  @override
  Future<Result<void>> deleteAccount(String accountId) =>
      _inner.deleteAccount(accountId);

  @override
  Future<Result<void>> copyTokenToClipboard(String accountId, bool app) =>
      _inner.copyTokenToClipboard(accountId, app);

  @override
  Future<Result<void>> clearLegacyPointsToken(String accountId) =>
      _inner.clearLegacyPointsToken(accountId);
}

class SpyDeviceRepository implements DeviceRepository {
  SpyDeviceRepository(this._inner, this._spy);

  final DeviceRepository _inner;
  final NetworkSpy _spy;

  @override
  Future<Result<List<DeviceInfo>>> syncFavoriteDevices() {
    _spy.record('device.syncFavoriteDevices');
    return _inner.syncFavoriteDevices();
  }

  @override
  Future<Result<DeviceInspection>> inspectDevice(String rawDeviceId) =>
      _inner.inspectDevice(rawDeviceId);

  @override
  Future<Result<DeviceAddResult>> addDevice(String rawDeviceId) =>
      _inner.addDevice(rawDeviceId);

  @override
  Future<Result<void>> editDeviceAlias(String deviceId, String alias) =>
      _inner.editDeviceAlias(deviceId, alias);

  @override
  Future<Result<String>> removeDevice(String deviceId) {
    _spy.record('device.removeDevice');
    return _inner.removeDevice(deviceId);
  }

  @override
  Future<Result<void>> selectControlCenterDevice(String deviceId) =>
      _inner.selectControlCenterDevice(deviceId);

  @override
  Future<Result<DeviceStartResult>> startDevice(String deviceId) {
    _spy.record('device.startDevice');
    return _inner.startDevice(deviceId);
  }

  @override
  Future<Result<DeviceStopResult>> stopDevice(String deviceId) {
    _spy.record('device.stopDevice');
    return _inner.stopDevice(deviceId);
  }

  @override
  Future<Result<void>> forceEndMonitoring() {
    _spy.record('device.forceEndMonitoring');
    return _inner.forceEndMonitoring();
  }

  @override
  Future<Result<bool>> reconcileWaterSession() {
    _spy.record('device.reconcileWaterSession');
    return _inner.reconcileWaterSession();
  }
}

class SpyDeviceStateRepository implements DeviceStateRepository {
  SpyDeviceStateRepository(this._inner);

  final DeviceStateRepository _inner;

  @override
  Stream<DeviceControlState> watch() => _inner.watch();
}

class SpyLoginRepository implements LoginRepository {
  SpyLoginRepository(this._inner, this._spy);

  final LoginRepository _inner;
  final NetworkSpy _spy;

  @override
  Future<Result<Captcha>> loadCaptcha(String phone) {
    _spy.record('login.loadCaptcha');
    return _inner.loadCaptcha(phone);
  }

  @override
  Future<Result<void>> sendSms(
    String phone,
    String graphCode,
    String captchaKey,
  ) {
    _spy.record('login.sendSms');
    return _inner.sendSms(phone, graphCode, captchaKey);
  }

  @override
  Future<Result<LoginResult>> login(
    String phone,
    String smsCode,
    LoginPlatformEnum platform,
  ) {
    _spy.record('login.login');
    return _inner.login(phone, smsCode, platform);
  }

  @override
  Future<Result<TokenInspection>> inspectToken(
    String token,
    String expectedPhone,
  ) => _inner.inspectToken(token, expectedPhone);
}

class SpyLoginStatusRepository implements LoginStatusRepository {
  SpyLoginStatusRepository(this._inner);

  final LoginStatusRepository _inner;

  @override
  Stream<List<AccountLoginStatus>> watch() => _inner.watch();
}

class SpyScanRepository implements ScanRepository {
  SpyScanRepository(this._inner);

  final ScanRepository _inner;

  @override
  Future<Result<ScanResult>> scanDevice() => _inner.scanDevice();

  @override
  Future<Result<void>> openAppSettings() => _inner.openAppSettings();
}

class SpyScoreRepository implements ScoreRepository {
  SpyScoreRepository(this._inner, this._spy);

  final ScoreRepository _inner;
  final NetworkSpy _spy;

  @override
  Future<Result<List<ScoreAccountOverview>>> loadScoreOverview() {
    _spy.record('score.loadScoreOverview');
    return _inner.loadScoreOverview();
  }

  @override
  Future<Result<bool>> openOfficialApp() => _inner.openOfficialApp();

  @override
  Future<Result<PointsActivationResult>> activatePoints() =>
      _inner.activatePoints();
}

class SpySettingsRepository implements SettingsRepository {
  SpySettingsRepository(this._inner);

  final SettingsRepository _inner;

  @override
  Future<Result<WaterUsageSettingsData>> readWaterUsageSettings() =>
      _inner.readWaterUsageSettings();

  @override
  Future<Result<void>> saveWaterUsageSettings(
    String amountYuan,
    String volumeMl,
    bool visible,
  ) => _inner.saveWaterUsageSettings(amountYuan, volumeMl, visible);

  @override
  Future<Result<AppearanceSettings>> readAppearanceSettings() =>
      _inner.readAppearanceSettings();

  @override
  Future<Result<void>> setThemeMode(AppThemeModeEnum mode) =>
      _inner.setThemeMode(mode);

  @override
  Future<Result<void>> setDynamicColor(bool enabled) =>
      _inner.setDynamicColor(enabled);

  @override
  Future<Result<AutoTaskSettingsData>> readAutoTaskSettings() =>
      _inner.readAutoTaskSettings();

  @override
  Future<Result<void>> setAutoTaskEnabled(bool enabled) =>
      _inner.setAutoTaskEnabled(enabled);

  @override
  Future<Result<void>> setAutoTaskTime(int hour, int minute) =>
      _inner.setAutoTaskTime(hour, minute);

  @override
  Future<Result<void>> openExactAlarmSettings() =>
      _inner.openExactAlarmSettings();

  @override
  Future<Result<void>> openBatteryOptimizationSettings() =>
      _inner.openBatteryOptimizationSettings();

  @override
  Future<Result<void>> requestNotificationPermission() =>
      _inner.requestNotificationPermission();

  @override
  Future<Result<void>> openNotificationSettings() =>
      _inner.openNotificationSettings();
}

class SpyStatsRepository implements StatsRepository {
  SpyStatsRepository(this._inner, this._spy);

  final StatsRepository _inner;
  final NetworkSpy _spy;

  @override
  Future<Result<String>> refreshRecentWaterBills() {
    _spy.record('stats.refreshRecentWaterBills');
    return _inner.refreshRecentWaterBills();
  }

  @override
  Future<Result<BillPage>> loadBills(String accountId, int page) {
    _spy.record('stats.loadBills');
    return _inner.loadBills(accountId, page);
  }

  @override
  Future<Result<BillRecord>> loadBillPayment(String accountId, String billId) {
    _spy.record('stats.loadBillPayment');
    return _inner.loadBillPayment(accountId, billId);
  }
}

class SpyTaskRepository implements TaskRepository {
  SpyTaskRepository(this._inner, this._spy);

  final TaskRepository _inner;
  final NetworkSpy _spy;

  @override
  Future<Result<bool>> isRiskConfirmed() => _inner.isRiskConfirmed();

  @override
  Future<Result<void>> confirmRisk() => _inner.confirmRisk();

  @override
  Future<Result<TaskStartResult>> startTasks() {
    _spy.record('task.startTasks');
    return _inner.startTasks();
  }

  @override
  Future<Result<TaskRunSnapshot>> currentTaskRun() => _inner.currentTaskRun();

  @override
  Future<Result<TaskOverview>> taskOverview() => _inner.taskOverview();

  @override
  Future<Result<void>> clearRunHistory() {
    _spy.record('task.clearRunHistory');
    return _inner.clearRunHistory();
  }
}

class SpyTaskRunRepository implements TaskRunRepository {
  SpyTaskRunRepository(this._inner);

  final TaskRunRepository _inner;

  @override
  Stream<TaskRunSnapshot> watch() => _inner.watch();
}

class SpyUpdateRepository implements UpdateRepository {
  SpyUpdateRepository(this._inner, this._spy);

  final UpdateRepository _inner;
  final NetworkSpy _spy;

  @override
  Future<Result<UpdateCheckResult>> checkUpdate() {
    _spy.record('update.checkUpdate');
    return _inner.checkUpdate();
  }

  @override
  Future<Result<AutoCheckResult>> checkUpdateIfDue() {
    _spy.record('update.checkUpdateIfDue');
    return _inner.checkUpdateIfDue();
  }

  @override
  Future<Result<AutoUpdateCheckEnum>> readUpdatePolicy() =>
      _inner.readUpdatePolicy();

  @override
  Future<Result<void>> setUpdatePolicy(AutoUpdateCheckEnum policy) =>
      _inner.setUpdatePolicy(policy);

  @override
  Future<Result<UpdateSourceEnum>> readUpdateSource() =>
      _inner.readUpdateSource();

  @override
  Future<Result<void>> setUpdateSource(UpdateSourceEnum source) =>
      _inner.setUpdateSource(source);

  @override
  Future<Result<void>> startUpdateDownload(
    String apkUrl,
    String sha256Url,
    String version,
  ) => _inner.startUpdateDownload(apkUrl, sha256Url, version);

  @override
  Future<Result<void>> cancelUpdateDownload() => _inner.cancelUpdateDownload();

  @override
  Future<Result<void>> installUpdate() => _inner.installUpdate();

  @override
  Future<Result<void>> clearUpdateCache() => _inner.clearUpdateCache();

  @override
  Future<Result<void>> openInstallPermissionSettings() =>
      _inner.openInstallPermissionSettings();

  @override
  Future<Result<String>> appVersion() => _inner.appVersion();

  @override
  Future<Result<void>> openExternalUrl(String url) =>
      _inner.openExternalUrl(url);

  @override
  Stream<UpdateCheckResult> watchStatus() => _inner.watchStatus();

  @override
  Stream<UpdateDownloadState> watchDownload() => _inner.watchDownload();
}

class SpyWalletRepository implements WalletRepository {
  SpyWalletRepository(this._inner, this._spy);

  final WalletRepository _inner;
  final NetworkSpy _spy;

  @override
  Future<Result<List<WalletInfo>>> loadWallets() {
    _spy.record('wallet.loadWallets');
    return _inner.loadWallets();
  }

  @override
  Future<Result<List<RechargeProductInfo>>> loadRechargeProducts(
    String endpointId,
  ) {
    _spy.record('wallet.loadRechargeProducts');
    return _inner.loadRechargeProducts(endpointId);
  }

  @override
  Future<Result<int>> loadAvailableScore() {
    _spy.record('wallet.loadAvailableScore');
    return _inner.loadAvailableScore();
  }

  @override
  Future<Result<ExchangeOptions>> loadExchangeOptions() {
    _spy.record('wallet.loadExchangeOptions');
    return _inner.loadExchangeOptions();
  }

  @override
  Future<Result<ExchangeQuote>> exchangeQuote(
    int unitScore,
    int quantity,
    int availableScore,
  ) => _inner.exchangeQuote(unitScore, quantity, availableScore);

  @override
  Future<Result<ExchangeResult>> exchangeScore(String endpointId, int score) {
    _spy.record('wallet.exchangeScore');
    return _inner.exchangeScore(endpointId, score);
  }

  @override
  Future<Result<AlipayResultData>> startRecharge(
    String endpointId,
    String ownerId,
    String productId,
  ) {
    _spy.record('wallet.startRecharge');
    return _inner.startRecharge(endpointId, ownerId, productId);
  }

  @override
  Future<Result<RechargeCheckResult>> checkRecharge(String orderId) {
    _spy.record('wallet.checkRecharge');
    return _inner.checkRecharge(orderId);
  }
}
