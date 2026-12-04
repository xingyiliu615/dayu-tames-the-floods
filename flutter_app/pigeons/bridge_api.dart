// 会话 2：Pigeon 通道接口定义（Dart <-> Kotlin bridge 的单一契约源）。
//
// 规则：
// - 本文件只做声明，不写实现。
// - DTO 只带展示所需字段：脱敏手机号、不透明 accountId、金额字符串（沿用核心单位与精度）、
//   水量、状态枚举、时间戳。禁止 token/盐值/完整手机号。
// - 所有 @HostApi 方法用 @async，Kotlin 侧生成 suspend 函数，可在 Dispatchers.IO 内执行。
// - 事件流用 @EventChannelApi。
// - 错误统一通过抛 FlutterError -> PlatformException(code, message)，code 稳定：
//   NETWORK / AUTH_EXPIRED / RISK_CONSENT_REQUIRED / RATE_LIMITED / INVALID_INPUT / UNKNOWN。

import 'package:pigeon/pigeon.dart';

// ============================ 枚举 ============================

enum TokenValidityEnum { unchecked, checking, valid, expired, failed }

enum WaterStartResultEnum { started, alreadyRunning, failed }

enum TaskStartResultEnum {
  started,
  alreadyRunning,
  riskNotConfirmed,
  noAccounts,
  failed,
}

enum TaskLanePhaseEnum {
  preparing,
  loading,
  signingIn,
  loadingMissions,
  runningMission,
  waiting,
  completed,
  failed,
}

enum TaskRunResultEnum { none, completed, partial, cancelled, failed }

enum AlipayResultKindEnum { success, processing, cancelled, failed }

enum RechargeStatusEnum { paid, failed, cancelled, pending, unavailable }

enum AppThemeModeEnum { system, light, dark }

enum AutoUpdateCheckEnum { off, onOpen, daily, weekly }

/// 更新源：自动（两源取高版本）/ GitHub / Gitee。
enum UpdateSourceEnum { auto, github, gitee }

enum LoginPlatformEnum { app, alipay }

// ============================ 登录 ============================

class Captcha {
  Uint8List bytes;
  String captchaKey;
}

class LoginResult {
  String message;
}

class TokenInspection {
  bool valid;
  String platform;
  String maskedPhone;
  String error;
  List<String> notices;
}

// ============================ 账户 ============================

class DeviceInfo {
  String id;
  String name;
  bool isControlCenterDevice;
}

class UsageSummary {
  String todayCostText;
  String monthCostText;
  String yearCostText;
  String todayWaterText;
  String monthWaterText;
  String yearWaterText;
  String syncNote;
  bool showWaterEstimate;
}

class DashboardSummary {
  String accountTitle;
  String accountSubtitle;
  String scoreTitle;
  String scoreSubtitle;
  bool hasAccount;
  bool hasAppToken;
  bool hasDevices;
  int accountCount;
  List<DeviceInfo> devices;
  UsageSummary usage;
  String appLoginStatusText;
  String alipayLoginStatusText;
}

class AccountSummary {
  String accountId;
  String maskedPhone;
  String title;
  bool isCurrent;
  String appLoginStatus;
  String alipayLoginStatus;
  String deviceSummary;

  /// 是否存在用水登录凭据（接水记录、钱包、充值需要）。
  bool hasAppToken;

  /// 是否存在积分凭据（旧版「积分登录」产生的 1,5 通道 token；积分读取与积分任务需要）。
  bool hasPointsToken;
}

class AccountLoginStatus {
  String accountId;
  TokenValidityEnum appStatus;
  TokenValidityEnum alipayStatus;
}

// ============================ 设备 ============================

class DeviceStartResult {
  WaterStartResultEnum result;
  String message;
}

class DeviceControlState {
  bool active;
  String deviceId;
  bool starting;
}

/// 只读的设备编号检查结果：解析与重复判断都在 Kotlin（DeviceIdParser + AccountStore）。
class DeviceInspection {
  String deviceId;
  bool valid;
  bool duplicate;
  String error;
}

// ============================ 扫码 ============================

class ScanResult {
  String deviceId;
  String error;
  bool cancelled;

  /// 相机权限被拒（含永久拒绝）；页面据此给出「去系统设置 / 重试 / 手动输入」引导。
  bool permissionDenied;
}

// ============================ 钱包 ============================

class WalletInfo {
  String endpointId;
  String name;
  String ownerId;
  String balanceText;
}

class RechargeProductInfo {
  String id;
  String name;
  String priceText;
  String originalPriceText;
  String description;
  bool hasDiscount;
}

class AlipayResultData {
  AlipayResultKindEnum kind;
  String message;

  /// 充值订单号；仅用于「查询本次充值结果」。未创建订单时为空串。
  String orderId;
}

/// 订单核对结果：status 沿用核心 3/4/9 与其它（待确认）。
class RechargeCheckResult {
  RechargeStatusEnum status;
  String message;
}

class ExchangeResult {
  String message;
  bool completed;
}

/// 积分兑换档位：每份消耗积分、对应金额（核心格式化）、按当前可用积分算出的最大份数。
class ExchangeOption {
  int unitScore;
  String moneyText;
  int maxQuantity;
}

class ExchangeOptions {
  int availableScore;
  List<ExchangeOption> options;
}

/// 兑换份数报价：规则复用核心 ScoreExchangeParser.totalScore，金额格式化在 Kotlin。
class ExchangeQuote {
  bool valid;
  int totalScore;
  String moneyText;
  String error;
}

// ============================ 积分概览 ============================

class ScoreLogEntry {
  String timeText;
  String scoreText;
  String title;
  bool isIncome;
}

/// 单个账号的积分概览（复用核心 ScoreUiStateFactory，账号名脱敏）。
class ScoreAccountOverview {
  String accountId;
  String accountName;
  int validScore;
  int totalScore;
  String validMoneyText;
  String totalMoneyText;
  bool ready;
  String message;
  List<ScoreLogEntry> logs;
  bool isCurrent;
  bool hasAppToken;
}

// ============================ 任务 ============================

class TaskLaneSnapshot {
  int laneId;
  int laneCount;
  int accountIndex;
  int accountCount;
  String accountLabel;
  String currentTask;
  TaskLanePhaseEnum phase;
  int gained;
}

/// 一条运行记录：核心日志的结构化展示（时间由 bridge 记录，账号/结果/已核验积分由 bridge 解析）。
class TaskRunRecord {
  /// 脱敏账号标签；空串表示“整体”（不属于某个账号的汇总行）。
  String accountLabel;
  String time;
  String text;
  bool failure;
  bool verified;
  int gained;
}

class TaskRunSnapshot {
  bool running;
  int totalGained;
  List<String> logs;
  List<TaskLaneSnapshot> lanes;
  TaskRunResultEnum result;
  List<TaskRunRecord> records;
}

/// 任务页顶部状态卡的数据：账号统计与可运行判断（复用核心 TaskUiStateFactory）。
class TaskOverview {
  int totalAccounts;
  int runnableAccounts;
  int dualPlatformAccounts;
  bool canRun;
  String summary;
}

class TaskStartResult {
  TaskStartResultEnum result;
  String message;
}

// ============================ 统计 / 账单 ============================

class PaymentPart {
  String label;
  String value;
}

class BillRecord {
  String id;
  String timeText;
  String title;
  String paymentText;
  bool paymentLoaded;
  String error;

  /// 估算水量（核心 WaterEstimate 格式化）；未加载或设置隐藏时为空串。
  String waterText;

  /// 支付明细拆分（核心 WaterBillPaymentUiState.parts）。
  List<PaymentPart> parts;
}

class BillPage {
  List<BillRecord> records;
  bool hasMore;
  String message;
}

// ============================ 设置 ============================

class WaterUsageSettingsData {
  bool visible;
  String amountYuan;
  String volumeMl;
}

class AppearanceSettings {
  AppThemeModeEnum mode;
  bool dynamicColor;
  bool isDark;
}

class AutoTaskSettingsData {
  bool enabled;
  int hour;
  int minute;
  bool canScheduleExactAlarms;
  bool ignoringBatteryOptimizations;
}

// ============================ 更新 ============================

class UpdateCheckResult {
  String status;
  String message;
  String availableVersion;
  String notes;

  /// 发布页（供浏览器打开）。
  String url;

  /// 应用内下载使用的固定命名 APK 与同 Release 的 .sha256 资源。
  String downloadUrl;
  String sha256Url;

  /// github / gitee / auto。
  String source;
}

/// 自动检查结果：`checked=false` 表示策略未到期（不发起网络请求）。
class AutoCheckResult {
  bool checked;
  UpdateCheckResult? result;
}

/// 应用内下载/安装状态（进度 0..100，未知时为 -1）。
class UpdateDownloadState {
  bool active;

  /// idle / downloading / verifying / ready / failed / cancelled / installed。
  String phase;
  int progress;
  String message;
  String version;
}

// ============================ Host API（Dart 调 Kotlin） ============================

@HostApi()
abstract class LoginApi {
  @async
  Captcha loadCaptcha(String phone);

  @async
  void sendSms(
    String phone,
    String graphCode,
    String captchaKey,
    LoginPlatformEnum platform,
  );

  @async
  LoginResult login(String phone, String smsCode, LoginPlatformEnum platform);

  @async
  TokenInspection inspectToken(String token, String expectedPhone);
}

@HostApi()
abstract class AccountApi {
  @async
  List<AccountSummary> listAccounts();

  @async
  DashboardSummary dashboardSummary();

  @async
  void setCurrentAccount(String accountId);

  @async
  void checkLoginStatus(String accountId);

  @async
  void deleteAccount(String accountId);

  @async
  void copyTokenToClipboard(String accountId, bool app);
}

@HostApi()
abstract class DeviceApi {
  @async
  List<DeviceInfo> syncFavoriteDevices();

  /// 只读检查：经核心 DeviceIdParser.normalize 解析，并判断是否已在本地设备列表。
  @async
  DeviceInspection inspectDevice(String rawDeviceId);

  @async
  void addDevice(String rawDeviceId);

  @async
  void editDeviceAlias(String deviceId, String alias);

  @async
  String removeDevice(String deviceId);

  @async
  void selectControlCenterDevice(String deviceId);

  @async
  DeviceStartResult startDevice(String deviceId);

  @async
  String stopDevice(String deviceId);
}

@HostApi()
abstract class ScanApi {
  @async
  ScanResult scanDevice();

  /// 相机权限被永久拒绝时，打开本应用的系统设置页。
  @async
  void openAppSettings();
}

@HostApi()
abstract class WalletApi {
  @async
  List<WalletInfo> loadWallets();

  @async
  List<RechargeProductInfo> loadRechargeProducts(String endpointId);

  @async
  int loadAvailableScore();

  /// 当前账号可用的兑换档位与最大份数（规则复用核心 ScoreExchangeParser）。
  @async
  ExchangeOptions loadExchangeOptions();

  /// 份数报价：规则复用核心，金额格式化在 Kotlin。
  @async
  ExchangeQuote exchangeQuote(int unitScore, int quantity, int availableScore);

  @async
  ExchangeResult exchangeScore(String endpointId, int score);

  @async
  AlipayResultData startRecharge(
    String endpointId,
    String ownerId,
    String productId,
  );

  @async
  RechargeCheckResult checkRecharge(String orderId);
}

@HostApi()
abstract class ScoreApi {
  /// 全部已登录账号的积分概览（复用核心 ScoreUiStateFactory，账号名脱敏）。
  @async
  List<ScoreAccountOverview> loadScoreOverview();
}

@HostApi()
abstract class TaskApi {
  @async
  bool isRiskConfirmed();

  @async
  void confirmRisk();

  @async
  TaskStartResult startTasks();

  @async
  TaskRunSnapshot currentTaskRun();

  @async
  TaskOverview taskOverview();
}

@HostApi()
abstract class StatsApi {
  @async
  String refreshRecentWaterBills();

  @async
  BillPage loadBills(String accountId, int page);

  @async
  BillRecord loadBillPayment(String accountId, String billId);
}

@HostApi()
abstract class SettingsApi {
  @async
  WaterUsageSettingsData readWaterUsageSettings();

  @async
  void saveWaterUsageSettings(String amountYuan, String volumeMl, bool visible);

  @async
  AppearanceSettings readAppearanceSettings();

  @async
  void setThemeMode(AppThemeModeEnum mode);

  @async
  void setDynamicColor(bool enabled);

  @async
  AutoTaskSettingsData readAutoTaskSettings();

  @async
  void setAutoTaskEnabled(bool enabled);

  @async
  void setAutoTaskTime(int hour, int minute);

  /// 打开系统的「闹钟与提醒」授权页（精确闹钟）。
  @async
  void openExactAlarmSettings();

  /// 打开系统的电池优化设置（忽略电池优化）。
  @async
  void openBatteryOptimizationSettings();
}

@HostApi()
abstract class UpdateApi {
  @async
  UpdateCheckResult checkUpdate();

  /// 按 `app_updates.policy` 判断是否到期；到期才检查（逻辑在 Kotlin，沿用 AppUpdateViewModel）。
  @async
  AutoCheckResult checkUpdateIfDue();

  @async
  AutoUpdateCheckEnum readUpdatePolicy();

  @async
  void setUpdatePolicy(AutoUpdateCheckEnum policy);

  @async
  UpdateSourceEnum readUpdateSource();

  @async
  void setUpdateSource(UpdateSourceEnum source);

  /// 应用内下载并校验固定命名的 APK 与 .sha256；进度经 watchUpdateDownload 推送。
  @async
  void startUpdateDownload(String apkUrl, String sha256Url, String version);

  @async
  void cancelUpdateDownload();

  /// 调起系统安装器（用户确认；不静默安装）。
  @async
  void installUpdate();

  @async
  void clearUpdateCache();

  /// 跳到系统「安装未知应用」授权页。
  @async
  void openInstallPermissionSettings();

  /// 当前安装包版本名（BuildConfig.VERSION_NAME）。
  @async
  String appVersion();

  /// 用系统浏览器打开 http(s) 链接（登录/更新/关于页的对外链接）。
  @async
  void openExternalUrl(String url);
}

// ============================ 事件流（Kotlin 推送到 Dart） ============================
// 注意：pigeon 要求所有事件流方法集中在同一个 @EventChannelApi 类中。

@EventChannelApi()
abstract class BridgeEventStream {
  DeviceControlState watchDeviceState();

  TaskRunSnapshot watchTaskRun();

  List<AccountLoginStatus> watchLoginStatus();

  UpdateCheckResult watchUpdateStatus();

  UpdateDownloadState watchUpdateDownload();
}
