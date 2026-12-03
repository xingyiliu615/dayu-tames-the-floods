import 'dart:convert' show base64Decode;
import 'dart:typed_data' show Uint8List;

import 'package:flutter/services.dart' show PlatformException;

import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';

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
      ),
      AccountSummary(
        accountId: 'acct-2',
        maskedPhone: '139****9000',
        title: '备用账户',
        isCurrent: false,
        appLoginStatus: '未登录',
        alipayLoginStatus: '未登录',
        deviceSummary: '无设备',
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
      accountSubtitle: '用水登录已完成 · 积分登录已完成',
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
    );

// ============================ 设备 ============================

List<DeviceInfo> fakeDevices() => <DeviceInfo>[
      DeviceInfo(id: 'dev-1', name: '客厅水表', isControlCenterDevice: true),
      DeviceInfo(id: 'dev-2', name: '厨房水表', isControlCenterDevice: false),
    ];

String fakeRemoveDeviceResult() => '设备已从本地移除';

String fakeStopDeviceResult() => '';

DeviceStartResult fakeDeviceStartResult() =>
    DeviceStartResult(result: WaterStartResultEnum.started, message: '已启动');

// ============================ 扫码 ============================

ScanResult fakeScanResult() =>
    ScanResult(deviceId: 'dev-3', error: '', cancelled: false);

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
        balanceText: '0.00',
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

AlipayResultData fakeAlipayResult() =>
    AlipayResultData(kind: AlipayResultKindEnum.success, message: '支付成功');

// ============================ 任务 ============================

bool fakeRiskConfirmed() => true;

TaskStartResult fakeTaskStartResult() =>
    TaskStartResult(result: TaskStartResultEnum.started, message: '任务已启动');

TaskRunSnapshot fakeTaskRun() => TaskRunSnapshot(
      running: true,
      totalGained: 100,
      logs: const ['开始执行', '登录成功', '领取积分'],
      lanes: <TaskLaneSnapshot>[
        TaskLaneSnapshot(
          laneId: 0,
          laneCount: 1,
          accountIndex: 0,
          accountCount: 1,
          accountLabel: 'acct-1',
          currentTask: '签到',
          phase: TaskLanePhaseEnum.runningMission,
          gained: 100,
        ),
      ],
      result: TaskRunResultEnum.none,
    );

TaskRunSnapshot fakeTaskRunEmpty() => TaskRunSnapshot(
      running: false,
      totalGained: 0,
      logs: const [],
      lanes: const [],
      result: TaskRunResultEnum.none,
    );

// ============================ 统计 / 账单 ============================

String fakeRefreshResult() => '已刷新';

BillPage fakeBillPage() => BillPage(
      records: <BillRecord>[
        BillRecord(
          id: 'bill-1',
          timeText: '2026-12',
          title: '水费账单',
          paymentText: '¥12.34',
          paymentLoaded: true,
          error: '',
        ),
        BillRecord(
          id: 'bill-2',
          timeText: '2026-11',
          title: '水费账单',
          paymentText: '¥10.00',
          paymentLoaded: true,
          error: '',
        ),
      ],
      hasMore: true,
      message: '',
    );

BillPage fakeBillPageEmpty() =>
    BillPage(records: const [], hasMore: false, message: '暂无账单');

BillRecord fakeBillRecord() => BillRecord(
      id: 'bill-1',
      timeText: '2026-12',
      title: '水费账单',
      paymentText: '¥12.34',
      paymentLoaded: true,
      error: '',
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
    );

AutoUpdateCheckEnum fakeUpdatePolicy() => AutoUpdateCheckEnum.daily;
