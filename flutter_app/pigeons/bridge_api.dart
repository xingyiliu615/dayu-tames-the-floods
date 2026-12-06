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
  alreadyCompleted,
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

/// 停止接水的结果：区分“已停止 / 本机没有会话 / 服务端拒绝 / 网络失败 / 登录失效”。
/// 页面据此决定是否提供「结束本次监测」兜底，而不是把错误当成成功。
enum DeviceStopOutcomeEnum {
  stopped,
  notMonitoring,
  serverRejected,
  network,
  loginExpired,
}

/// 添加设备的结果：`favorited` 表示是否同步加入服务端收藏（用于拿到官方设备名）。
class DeviceAddResult {
  bool favorited;
  String message;
}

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

  /// 用户设置的本地别名；空串表示未设置。用于撤销删除时只恢复真正的别名，
  /// 不把回退显示名（“设备 123456”）固化成别名。
  String alias;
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

  /// 是否成功拿到积分接口的明确响应（网络失败时为 false，不弹“未开通”提示）。
  bool pointsKnown;

  /// 服务端是否已有可用积分档案；pointsKnown && !pointsEnabled 时才提示去官方开通。
  bool pointsEnabled;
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

  /// 是否仍有历史 1,5（支付宝小程序）凭据。任务链路会优先使用它，
  /// 过期的 1,5 token 会遮住有效的 appToken；UI 需要能看见并允许清除。
  bool hasLegacyPointsToken;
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

  /// 该会话所属账号的不透明 accountId（SHA-256(手机号)）；空串表示未知。
  /// Dart 只对当前账号展示运行态，避免切换账号后把旧账号的会话显示成新账号的。
  String accountId;
}

/// 停止接水的结构化结果；message 为服务端/本机提示，outcome 决定页面动作。
class DeviceStopResult {
  DeviceStopOutcomeEnum outcome;
  String message;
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

/// 一键开启积分（自动完成一次官方签到）的结果。
class PointsActivationResult {
  bool success;
  String message;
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

  /// 有登录但服务端没有积分档案/未启用积分的账号数；0 表示全部可用。
  int pointsBlockedAccounts;

  /// 今日积分按“任务列表 score×limit + 当日签到分”计算；dailyKnown 为 false 时不要展示分母。
  bool dailyKnown;
  int dailyTotalPoints;
  int dailyEarnedPoints;
  bool dailyComplete;
  int dailyAccountCount;
  int dailyCompleteAccounts;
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
  void sendSms(String phone, String graphCode, String captchaKey);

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

  /// 清除历史 1,5（支付宝小程序）积分凭据，保留 appToken。
  /// 用于过期 1,5 token 遮住有效 appToken 的账号；不改变当前账号与设备。
  @async
  void clearLegacyPointsToken(String accountId);
}

@HostApi()
abstract class DeviceApi {
  @async
  List<DeviceInfo> syncFavoriteDevices();

  /// 只读检查：经核心 DeviceIdParser.normalize 解析，并判断是否已在本地设备列表。
  @async
  DeviceInspection inspectDevice(String rawDeviceId);

  @async
  DeviceAddResult addDevice(String rawDeviceId);

  @async
  void editDeviceAlias(String deviceId, String alias);

  @async
  String removeDevice(String deviceId);

  @async
  void selectControlCenterDevice(String deviceId);

  @async
  DeviceStartResult startDevice(String deviceId);

  @async
  DeviceStopResult stopDevice(String deviceId);

  /// 仅结束本机监测会话（复用 WaterService 的 STOP_MONITORING），不再向设备发 /dev/end。
  /// 用于设备已物理停止、但本机会话卡在运行中/查询中的场景；页面必须二次确认并说明风险。
  @async
  void forceEndMonitoring();

  /// 回前台只读核对：若本次会话开始后服务端已有完成账单，自动结束本机监测。
  /// 没有会话、无 token、网络失败或账单尚未完成时返回 false；不发送 /dev/end。
  @async
  bool reconcileWaterSession();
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

  /// 打开官方慧生活798 App 的首页；未安装时尝试打开应用商店搜索。
  /// 返回 false 表示两者都没有可处理的应用，页面给出手动搜索提示。
  @async
  bool openOfficialApp();

  /// 用当前账号完成一次官方积分签到，用于创建/激活积分档案。
  /// 只在用户明确点击「一键开启积分」时调用；会写入签到、可能获得今日积分。
  @async
  PointsActivationResult activatePoints();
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

  /// 清空本机保存的全部运行记录；任务运行中由原生拒绝。
  @async
  void clearTaskRunHistory();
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

  /// 应用打开时请求 Android 13+ 通知运行时权限；已授权/请求中时为空操作。
  @async
  void requestNotificationPermission();

  /// 打开本应用的通知系统设置页（动态岛/实时更新开关由系统控制）。
  @async
  void openNotificationSettings();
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
