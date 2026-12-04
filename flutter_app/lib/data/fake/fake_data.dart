import 'dart:convert' show base64Decode;
import 'dart:typed_data' show Uint8List;

import 'package:flutter/services.dart' show PlatformException;

import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';

export 'fake_task_data.dart';

/// 脱敏种子数据。
///
/// 禁止出现 token / 盐值 / 完整手机号；金额使用已格式化字符串。
const String _maskedPhone = '138****8000';

/// 根据 [scenario] 决定返回值：`error` 抛 PlatformException，`slow` 延迟后返回 data。
Future<T> resolveFake<T>(
  FakeScenario scenario, {
  required T Function() data,
  required T Function() empty,
}) async {
  if (scenario == FakeScenario.error) {
    throw PlatformException(code: 'NETWORK', message: '模拟网络错误');
  }
  if (scenario == FakeScenario.slow) {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
  return scenario == FakeScenario.empty ? empty() : data();
}

/// `void` 版本的 [resolveFake]。
Future<void> resolveFakeUnit(FakeScenario scenario) async {
  if (scenario == FakeScenario.error) {
    throw PlatformException(code: 'NETWORK', message: '模拟网络错误');
  }
  if (scenario == FakeScenario.slow) {
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
}

// ============================ 登录 ============================

/// 1×1 透明 PNG：保证 debug/测试里 `Image.memory` 能解码（真实接口返回图片字节）。
const String _fakeCaptchaPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

Captcha fakeCaptcha() => Captcha(
  bytes: base64Decode(_fakeCaptchaPngBase64),
  captchaKey: 'fake-captcha-key',
);

Captcha fakeCaptchaEmpty() => Captcha(bytes: Uint8List(0), captchaKey: '');

LoginResult fakeLoginResult() => LoginResult(message: '登录成功');

TokenInspection fakeTokenInspection() => TokenInspection(
  valid: true,
  platform: 'app',
  maskedPhone: _maskedPhone,
  error: '',
  notices: const ['示例提示'],
);

// ============================ 账户 ============================

List<AccountSummary> fakeAccounts() => <AccountSummary>[
  AccountSummary(
    accountId: 'acct-1',
    maskedPhone: _maskedPhone,
    title: '默认账户',
    isCurrent: true,
    appLoginStatus: '有效',
    alipayLoginStatus: '随用水登录可用',
    deviceSummary: '2 台设备',
    hasAppToken: true,
    hasLegacyPointsToken: false,
  ),
  AccountSummary(
    accountId: 'acct-2',
    maskedPhone: '139****9000',
    title: '备用账户',
    isCurrent: false,
    appLoginStatus: '未登录',
    alipayLoginStatus: '未登录',
    deviceSummary: '无设备',
    hasAppToken: false,
    hasLegacyPointsToken: false,
  ),
];

UsageSummary fakeUsageSummary() => UsageSummary(
  todayCostText: '¥0.35',
  monthCostText: '¥12.34',
  yearCostText: '¥98.76',
  todayWaterText: '100 L',
  monthWaterText: '3.5 m³',
  yearWaterText: '42.0 m³',
  syncNote: '已同步',
  showWaterEstimate: true,
);

DashboardSummary fakeDashboard() => DashboardSummary(
  accountTitle: '默认账户',
  accountSubtitle: '登录已完成',
  scoreTitle: '≈¥12.34',
  scoreSubtitle: '钱包 ¥11.00  +  积分 1234（≈¥1.23）',
  hasAccount: true,
  hasAppToken: true,
  hasDevices: true,
  accountCount: 1,
  devices: fakeDevices(),
  usage: fakeUsageSummary(),
  appLoginStatusText: '已登录',
  alipayLoginStatusText: '已登录',
  pointsKnown: true,
  pointsEnabled: true,
);

// ============================ 设备 ============================

List<DeviceInfo> fakeDevices() => <DeviceInfo>[
  DeviceInfo(
    id: 'dev-1',
    name: '客厅水表',
    alias: '',
    isControlCenterDevice: true,
  ),
  DeviceInfo(
    id: 'dev-2',
    name: '厨房水表',
    alias: '',
    isControlCenterDevice: false,
  ),
];

String fakeRemoveDeviceResult() => '设备已从本地移除';

DeviceStopResult fakeStopDeviceResult() => DeviceStopResult(
  outcome: DeviceStopOutcomeEnum.stopped,
  message: '',
);

DeviceStartResult fakeDeviceStartResult() =>
    DeviceStartResult(result: WaterStartResultEnum.started, message: '已启动');

// ============================ 扫码 ============================

ScanResult fakeScanResult() => ScanResult(
  deviceId: 'dev-3',
  error: '',
  cancelled: false,
  permissionDenied: false,
);

ScanResult fakeScanPermissionDenied() => ScanResult(
  deviceId: '',
  error: '需要相机权限才能扫码，可改为手动输入设备编号',
  cancelled: false,
  permissionDenied: true,
);

DeviceInspection fakeDeviceInspection({
  bool valid = true,
  bool duplicate = false,
}) => DeviceInspection(
  deviceId: valid ? 'dev-3' : '',
  valid: valid,
  duplicate: duplicate,
  error: valid ? '' : '请输入有效的设备编号',
);

// ============================ 钱包 ============================

List<WalletInfo> fakeWallets() => <WalletInfo>[
  WalletInfo(
    endpointId: 'ep-1',
    name: '家庭钱包',
    ownerId: 'owner-1',
    balanceText: '¥12.34',
  ),
  WalletInfo(
    endpointId: 'ep-2',
    name: '备用钱包',
    ownerId: 'owner-2',
    balanceText: '¥0.00',
  ),
];

List<RechargeProductInfo> fakeRechargeProducts() => <RechargeProductInfo>[
  RechargeProductInfo(
    id: 'prod-1',
    name: '10 元充值',
    priceText: '¥10.00',
    originalPriceText: '¥10.00',
    description: '基础充值',
    hasDiscount: false,
  ),
  RechargeProductInfo(
    id: 'prod-2',
    name: '50 元充值',
    priceText: '¥45.00',
    originalPriceText: '¥50.00',
    description: '限时优惠',
    hasDiscount: true,
  ),
];

int fakeAvailableScore() => 1234;

ExchangeResult fakeExchangeResult() =>
    ExchangeResult(message: '兑换成功', completed: true);

AlipayResultData fakeAlipayResult() => AlipayResultData(
  kind: AlipayResultKindEnum.success,
  message: '充值订单已付款',
  orderId: 'order-1',
);

AlipayResultData fakeAlipayCancelled() => AlipayResultData(
  kind: AlipayResultKindEnum.cancelled,
  message: '已取消支付',
  orderId: 'order-1',
);

AlipayResultData fakeAlipayFailed() => AlipayResultData(
  kind: AlipayResultKindEnum.failed,
  message: '支付失败',
  orderId: '',
);

AlipayResultData fakeAlipayProcessing() => AlipayResultData(
  kind: AlipayResultKindEnum.processing,
  message: '充值订单尚未确认付款，请稍后查询；如已付款，请勿重复充值',
  orderId: 'order-1',
);

RechargeCheckResult fakeRechargeCheckResult({
  RechargeStatusEnum status = RechargeStatusEnum.paid,
}) => RechargeCheckResult(
  status: status,
  message: switch (status) {
    RechargeStatusEnum.paid => '充值订单已付款',
    RechargeStatusEnum.failed => '充值订单付款失败',
    RechargeStatusEnum.cancelled => '充值订单已取消',
    RechargeStatusEnum.pending => '充值订单尚未确认付款，请稍后查询；如已付款，请勿重复充值',
    RechargeStatusEnum.unavailable => '查询充值订单失败，请稍后重试',
  },
);

ExchangeOptions fakeExchangeOptions() => ExchangeOptions(
  availableScore: 1234,
  options: <ExchangeOption>[
    ExchangeOption(unitScore: 100, moneyText: '¥0.10', maxQuantity: 12),
    ExchangeOption(unitScore: 1000, moneyText: '¥1.00', maxQuantity: 1),
  ],
);

ExchangeQuote fakeExchangeQuote({
  bool valid = true,
  int unitScore = 100,
  int quantity = 1,
}) => ExchangeQuote(
  valid: valid,
  totalScore: valid ? unitScore * quantity : 0,
  moneyText: valid ? '¥0.10' : '',
  error: valid ? '' : '份数无效或积分不足，请重新选择',
);

List<ScoreAccountOverview> fakeScoreOverview() => <ScoreAccountOverview>[
  ScoreAccountOverview(
    accountId: 'acct-1',
    accountName: '默认账户',
    validScore: 1234,
    totalScore: 2345,
    validMoneyText: '≈1.23元',
    totalMoneyText: '≈2.35元',
    ready: true,
    message: '最近 2 条积分记录',
    isCurrent: true,
    hasAppToken: true,
    logs: <ScoreLogEntry>[
      ScoreLogEntry(
        timeText: '12-03 10:00',
        scoreText: '+5',
        title: '积分任务',
        isIncome: true,
      ),
      ScoreLogEntry(
        timeText: '12-02 09:00',
        scoreText: '-100',
        title: '接水积分消费',
        isIncome: false,
      ),
    ],
  ),
  ScoreAccountOverview(
    accountId: 'acct-2',
    accountName: '139****9000',
    validScore: 0,
    totalScore: 0,
    validMoneyText: '≈0.00元',
    totalMoneyText: '≈0.00元',
    ready: false,
    message: '积分信息获取失败',
    isCurrent: false,
    hasAppToken: false,
    logs: const <ScoreLogEntry>[],
  ),
];

// ============================ 任务 ============================
// 任务域 fake 数据见 fake_task_data.dart，并由本文件导出，保持既有 import 可用。

// ============================ 统计 / 账单 ============================

String fakeRefreshResult() => '已刷新';

BillPage fakeBillPage() => BillPage(
  records: <BillRecord>[
    BillRecord(
      id: 'bill-1',
      timeText: '12-03 10:00',
      title: '客厅水表',
      paymentText: '',
      paymentLoaded: false,
      error: '',
      waterText: '',
      parts: const <PaymentPart>[],
    ),
    BillRecord(
      id: 'bill-2',
      timeText: '12-02 09:00',
      title: '厨房水表',
      paymentText: '',
      paymentLoaded: false,
      error: '',
      waterText: '',
      parts: const <PaymentPart>[],
    ),
  ],
  hasMore: true,
  message: '已加载 1 页账单 · 仅显示接水消费',
);

BillPage fakeBillPageLast() => BillPage(
  records: <BillRecord>[
    BillRecord(
      id: 'bill-3',
      timeText: '12-01 08:00',
      title: '阳台水表',
      paymentText: '',
      paymentLoaded: false,
      error: '',
      waterText: '',
      parts: const <PaymentPart>[],
    ),
  ],
  hasMore: false,
  message: '已加载全部可查询账单 · 仅显示接水消费',
);

BillPage fakeBillPageEmpty() =>
    BillPage(records: const [], hasMore: false, message: '暂无已完成的接水记录');

BillRecord fakeBillRecord() => BillRecord(
  id: 'bill-1',
  timeText: '',
  title: '',
  paymentText: '¥12.34',
  paymentLoaded: true,
  error: '',
  waterText: '38.6 L',
  parts: <PaymentPart>[PaymentPart(label: '金额支付（渠道未标明）', value: '¥12.34')],
);

// ============================ 设置 ============================

WaterUsageSettingsData fakeWaterUsageSettings() =>
    WaterUsageSettingsData(visible: true, amountYuan: '3.50', volumeMl: '1000');

AppearanceSettings fakeAppearanceSettings() => AppearanceSettings(
  mode: AppThemeModeEnum.system,
  dynamicColor: true,
  isDark: false,
);

AutoTaskSettingsData fakeAutoTaskSettings() => AutoTaskSettingsData(
  enabled: true,
  hour: 8,
  minute: 30,
  canScheduleExactAlarms: true,
  ignoringBatteryOptimizations: false,
);

// ============================ 更新 ============================

UpdateCheckResult fakeUpdateCheckResult() => UpdateCheckResult(
  status: '发现新版本 v5.6.0',
  message: '',
  availableVersion: '5.6.0',
  notes: '修复若干问题',
  url: '',
  downloadUrl: '',
  sha256Url: '',
  source: 'auto',
);

AutoUpdateCheckEnum fakeUpdatePolicy() => AutoUpdateCheckEnum.daily;
