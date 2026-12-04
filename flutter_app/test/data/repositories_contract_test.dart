import 'package:flutter_test/flutter_test.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/fake/fake_scenario.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/data/repositories/account_repository.dart';
import 'package:dayu_zhishui/data/repositories/device_repository.dart';
import 'package:dayu_zhishui/data/repositories/login_repository.dart';
import 'package:dayu_zhishui/data/repositories/scan_repository.dart';
import 'package:dayu_zhishui/data/repositories/score_repository.dart';
import 'package:dayu_zhishui/data/repositories/settings_repository.dart';
import 'package:dayu_zhishui/data/repositories/stats_repository.dart';
import 'package:dayu_zhishui/data/repositories/task_repository.dart';
import 'package:dayu_zhishui/data/repositories/update_repository.dart';
import 'package:dayu_zhishui/data/repositories/wallet_repository.dart';

typedef _MethodCase = ({
  String name,
  bool hasValue,
  Future<Result<dynamic>> Function() call,
});

Future<void> _checkData(List<_MethodCase> cases) async {
  for (final c in cases) {
    final r = await c.call();
    expect(r.isOk, isTrue, reason: c.name);
    if (c.hasValue) {
      expect(r.valueOrNull, isNotNull, reason: c.name);
    }
  }
}

Future<void> _checkError(List<_MethodCase> cases) async {
  for (final c in cases) {
    final r = await c.call();
    expect(r.isErr, isTrue, reason: c.name);
    expect(r.errorOrNull?.code, AppErrorCode.network, reason: c.name);
    expect(r.errorOrNull?.message, isNotEmpty, reason: c.name);
  }
}

Future<void> _checkSlow(List<_MethodCase> cases) async {
  for (final c in cases) {
    final sw = Stopwatch()..start();
    final r = await c.call();
    sw.stop();
    expect(r.isOk, isTrue, reason: c.name);
    expect(sw.elapsedMilliseconds, greaterThanOrEqualTo(250), reason: c.name);
  }
}

Future<void> _checkEmptyList(List<_MethodCase> cases) async {
  for (final c in cases) {
    final r = await c.call();
    expect(r.isOk, isTrue, reason: c.name);
    expect(r.valueOrNull, isA<List<dynamic>>(), reason: c.name);
    expect(r.valueOrNull as List<dynamic>, isEmpty, reason: c.name);
  }
}

void main() {
  group('LoginRepository', () {
    final data = FakeLoginRepository(FakeScenario.data);
    final error = FakeLoginRepository(FakeScenario.error);
    final slow = FakeLoginRepository(FakeScenario.slow);

    List<_MethodCase> all(FakeLoginRepository repo) => <_MethodCase>[
      (
        name: 'loadCaptcha',
        hasValue: true,
        call: () => repo.loadCaptcha('138****8000'),
      ),
      (
        name: 'sendSms',
        hasValue: false,
        call: () => repo.sendSms(
          '138****8000',
          'g',
          'k',
          LoginPlatformEnum.app,
        ),
      ),
      (
        name: 'login',
        hasValue: true,
        call: () => repo.login('138****8000', '123456', LoginPlatformEnum.app),
      ),
      (
        name: 'inspectToken',
        hasValue: true,
        call: () => repo.inspectToken('t', '138****8000'),
      ),
    ];

    test('data 场景', () async => _checkData(all(data)));
    test('error 场景', () async => _checkError(all(error)));
    test('slow 场景', () async => _checkSlow(all(slow)));

    test('inspectToken data 字段符合预期', () async {
      final r = await data.inspectToken('t', '138****8000');
      expect(r.valueOrNull?.valid, isTrue);
      expect(r.valueOrNull?.maskedPhone, '138****8000');
    });

    test('loadCaptcha data 非空字节', () async {
      final r = await data.loadCaptcha('138****8000');
      expect(r.valueOrNull?.bytes, isNotEmpty);
    });
  });

  group('AccountRepository', () {
    final data = FakeAccountRepository(FakeScenario.data);
    final empty = FakeAccountRepository(FakeScenario.empty);
    final error = FakeAccountRepository(FakeScenario.error);
    final slow = FakeAccountRepository(FakeScenario.slow);

    List<_MethodCase> all(FakeAccountRepository repo) => <_MethodCase>[
      (name: 'listAccounts', hasValue: true, call: repo.listAccounts),
      (name: 'dashboardSummary', hasValue: true, call: repo.dashboardSummary),
      (
        name: 'setCurrentAccount',
        hasValue: false,
        call: () => repo.setCurrentAccount('acct-1'),
      ),
      (
        name: 'checkLoginStatus',
        hasValue: false,
        call: () => repo.checkLoginStatus('acct-1'),
      ),
      (
        name: 'deleteAccount',
        hasValue: false,
        call: () => repo.deleteAccount('acct-1'),
      ),
      (
        name: 'copyTokenToClipboard',
        hasValue: false,
        call: () => repo.copyTokenToClipboard('acct-1', true),
      ),
    ];

    test('data 场景', () async => _checkData(all(data)));
    test('error 场景', () async => _checkError(all(error)));
    test('slow 场景', () async => _checkSlow(all(slow)));

    test('listAccounts empty 场景返回空集合', () async {
      await _checkEmptyList(<_MethodCase>[
        (name: 'listAccounts', hasValue: true, call: empty.listAccounts),
      ]);
    });

    test('listAccounts data 字段符合预期', () async {
      final r = await data.listAccounts();
      final accounts = r.valueOrNull!;
      expect(accounts.length, greaterThan(0));
      expect(accounts.first.maskedPhone, '138****8000');
      expect(accounts.first.accountId, 'acct-1');
    });
  });

  group('DeviceRepository', () {
    final data = FakeDeviceRepository(FakeScenario.data);
    final empty = FakeDeviceRepository(FakeScenario.empty);
    final error = FakeDeviceRepository(FakeScenario.error);
    final slow = FakeDeviceRepository(FakeScenario.slow);

    List<_MethodCase> all(FakeDeviceRepository repo) => <_MethodCase>[
      (
        name: 'syncFavoriteDevices',
        hasValue: true,
        call: repo.syncFavoriteDevices,
      ),
      (
        name: 'inspectDevice',
        hasValue: true,
        call: () => repo.inspectDevice('raw-1'),
      ),
      (name: 'addDevice', hasValue: false, call: () => repo.addDevice('raw-1')),
      (
        name: 'editDeviceAlias',
        hasValue: false,
        call: () => repo.editDeviceAlias('dev-1', '别名'),
      ),
      (
        name: 'removeDevice',
        hasValue: true,
        call: () => repo.removeDevice('dev-1'),
      ),
      (
        name: 'selectControlCenterDevice',
        hasValue: false,
        call: () => repo.selectControlCenterDevice('dev-1'),
      ),
      (
        name: 'startDevice',
        hasValue: true,
        call: () => repo.startDevice('dev-1'),
      ),
      (
        name: 'stopDevice',
        hasValue: true,
        call: () => repo.stopDevice('dev-1'),
      ),
    ];

    test('data 场景', () async => _checkData(all(data)));
    test('error 场景', () async => _checkError(all(error)));
    test('slow 场景', () async => _checkSlow(all(slow)));

    test('syncFavoriteDevices empty 场景返回空集合', () async {
      await _checkEmptyList(<_MethodCase>[
        (
          name: 'syncFavoriteDevices',
          hasValue: true,
          call: empty.syncFavoriteDevices,
        ),
      ]);
    });

    test('syncFavoriteDevices data 字段符合预期', () async {
      final r = await data.syncFavoriteDevices();
      expect(r.valueOrNull!.first.id, 'dev-1');
    });
  });

  group('ScanRepository', () {
    final data = FakeScanRepository(FakeScenario.data);
    final error = FakeScanRepository(FakeScenario.error);
    final slow = FakeScanRepository(FakeScenario.slow);

    List<_MethodCase> all(FakeScanRepository repo) => <_MethodCase>[
      (name: 'scanDevice', hasValue: true, call: repo.scanDevice),
      (name: 'openAppSettings', hasValue: false, call: repo.openAppSettings),
    ];

    test('data 场景', () async => _checkData(all(data)));
    test('error 场景', () async => _checkError(all(error)));
    test('slow 场景', () async => _checkSlow(all(slow)));

    test('scanDevice data 字段符合预期', () async {
      final r = await data.scanDevice();
      expect(r.valueOrNull?.cancelled, isFalse);
      expect(r.valueOrNull?.deviceId, isNotEmpty);
    });
  });

  group('WalletRepository', () {
    final data = FakeWalletRepository(FakeScenario.data);
    final empty = FakeWalletRepository(FakeScenario.empty);
    final error = FakeWalletRepository(FakeScenario.error);
    final slow = FakeWalletRepository(FakeScenario.slow);

    List<_MethodCase> all(FakeWalletRepository repo) => <_MethodCase>[
      (name: 'loadWallets', hasValue: true, call: repo.loadWallets),
      (
        name: 'loadRechargeProducts',
        hasValue: true,
        call: () => repo.loadRechargeProducts('ep-1'),
      ),
      (
        name: 'loadAvailableScore',
        hasValue: true,
        call: repo.loadAvailableScore,
      ),
      (
        name: 'loadExchangeOptions',
        hasValue: true,
        call: repo.loadExchangeOptions,
      ),
      (
        name: 'exchangeQuote',
        hasValue: true,
        call: () => repo.exchangeQuote(100, 1, 1234),
      ),
      (
        name: 'exchangeScore',
        hasValue: true,
        call: () => repo.exchangeScore('ep-1', 100),
      ),
      (
        name: 'startRecharge',
        hasValue: true,
        call: () => repo.startRecharge('ep-1', 'owner-1', 'prod-1'),
      ),
      (
        name: 'checkRecharge',
        hasValue: true,
        call: () => repo.checkRecharge('order-1'),
      ),
    ];

    test('data 场景', () async => _checkData(all(data)));
    test('error 场景', () async => _checkError(all(error)));
    test('slow 场景', () async => _checkSlow(all(slow)));

    test('集合方法 empty 场景返回空集合', () async {
      await _checkEmptyList(<_MethodCase>[
        (name: 'loadWallets', hasValue: true, call: empty.loadWallets),
        (
          name: 'loadRechargeProducts',
          hasValue: true,
          call: () => empty.loadRechargeProducts('ep-1'),
        ),
      ]);
    });

    test('loadAvailableScore data 字段符合预期', () async {
      final r = await data.loadAvailableScore();
      expect(r.valueOrNull, 1234);
    });

    test('loadWallets data 字段符合预期', () async {
      final r = await data.loadWallets();
      expect(r.valueOrNull!.first.balanceText, '¥12.34');
    });
  });

  group('TaskRepository', () {
    final data = FakeTaskRepository(FakeScenario.data);
    final empty = FakeTaskRepository(FakeScenario.empty);
    final error = FakeTaskRepository(FakeScenario.error);
    final slow = FakeTaskRepository(FakeScenario.slow);

    List<_MethodCase> all(FakeTaskRepository repo) => <_MethodCase>[
      (name: 'isRiskConfirmed', hasValue: true, call: repo.isRiskConfirmed),
      (name: 'confirmRisk', hasValue: false, call: repo.confirmRisk),
      (name: 'startTasks', hasValue: true, call: repo.startTasks),
      (name: 'currentTaskRun', hasValue: true, call: repo.currentTaskRun),
      (name: 'taskOverview', hasValue: true, call: repo.taskOverview),
    ];

    test('data 场景', () async => _checkData(all(data)));
    test('error 场景', () async => _checkError(all(error)));
    test('slow 场景', () async => _checkSlow(all(slow)));

    test('currentTaskRun empty 场景返回空 lanes', () async {
      final r = await empty.currentTaskRun();
      expect(r.isOk, isTrue);
      expect(r.valueOrNull?.lanes, isEmpty);
    });

    test('currentTaskRun 记录带账号、时间与已核验积分', () async {
      final r = await data.currentTaskRun();
      final verified = r.valueOrNull!.records
          .where((record) => record.verified)
          .toList(growable: false);
      expect(verified, isNotEmpty);
      expect(verified.first.accountLabel, isNotEmpty);
      expect(verified.first.time, isNotEmpty);
      expect(verified.first.gained, greaterThan(0));
    });

    test('taskOverview empty 场景返回 0 个可运行账号', () async {
      final r = await empty.taskOverview();
      expect(r.valueOrNull?.runnableAccounts, 0);
      expect(r.valueOrNull?.canRun, isFalse);
    });

    test('isRiskConfirmed data 字段符合预期', () async {
      final r = await data.isRiskConfirmed();
      expect(r.valueOrNull, isTrue);
    });
  });

  group('StatsRepository', () {
    final data = FakeStatsRepository(FakeScenario.data);
    final empty = FakeStatsRepository(FakeScenario.empty);
    final error = FakeStatsRepository(FakeScenario.error);
    final slow = FakeStatsRepository(FakeScenario.slow);

    List<_MethodCase> all(FakeStatsRepository repo) => <_MethodCase>[
      (
        name: 'refreshRecentWaterBills',
        hasValue: true,
        call: repo.refreshRecentWaterBills,
      ),
      (
        name: 'loadBills',
        hasValue: true,
        call: () => repo.loadBills('acct-1', 0),
      ),
      (
        name: 'loadBillPayment',
        hasValue: true,
        call: () => repo.loadBillPayment('acct-1', 'bill-1'),
      ),
    ];

    test('data 场景', () async => _checkData(all(data)));
    test('error 场景', () async => _checkError(all(error)));
    test('slow 场景', () async => _checkSlow(all(slow)));

    test('loadBills empty 场景返回空 records', () async {
      final r = await empty.loadBills('acct-1', 0);
      expect(r.isOk, isTrue);
      expect(r.valueOrNull?.records, isEmpty);
    });

    test('loadBills data 字段符合预期', () async {
      final r = await data.loadBills('acct-1', 0);
      expect(r.valueOrNull?.records.length, 2);
    });

    test('loadBillPayment data 字段符合预期', () async {
      final r = await data.loadBillPayment('acct-1', 'bill-1');
      expect(r.valueOrNull?.paymentText, '¥12.34');
      expect(r.valueOrNull?.waterText, isNotEmpty);
      expect(r.valueOrNull?.parts, isNotEmpty);
    });
  });

  group('ScoreRepository', () {
    final data = FakeScoreRepository(FakeScenario.data);
    final empty = FakeScoreRepository(FakeScenario.empty);
    final error = FakeScoreRepository(FakeScenario.error);
    final slow = FakeScoreRepository(FakeScenario.slow);

    List<_MethodCase> all(FakeScoreRepository repo) => <_MethodCase>[
      (name: 'loadScoreOverview', hasValue: true, call: repo.loadScoreOverview),
    ];

    test('data 场景', () async => _checkData(all(data)));
    test('error 场景', () async => _checkError(all(error)));
    test('slow 场景', () async => _checkSlow(all(slow)));

    test('overview empty 场景返回空集合', () async {
      await _checkEmptyList(<_MethodCase>[
        (
          name: 'loadScoreOverview',
          hasValue: true,
          call: empty.loadScoreOverview,
        ),
      ]);
    });

    test('overview data 字段符合预期', () async {
      final r = await data.loadScoreOverview();
      final accounts = r.valueOrNull!;
      expect(accounts, isNotEmpty);
      expect(accounts.first.accountName, isNotEmpty);
      expect(accounts.first.accountId, isNotEmpty);
      expect(accounts.first.logs, isNotEmpty);
    });
  });

  group('SettingsRepository', () {
    final data = FakeSettingsRepository(FakeScenario.data);
    final error = FakeSettingsRepository(FakeScenario.error);
    final slow = FakeSettingsRepository(FakeScenario.slow);

    List<_MethodCase> all(FakeSettingsRepository repo) => <_MethodCase>[
      (
        name: 'readWaterUsageSettings',
        hasValue: true,
        call: repo.readWaterUsageSettings,
      ),
      (
        name: 'saveWaterUsageSettings',
        hasValue: false,
        call: () => repo.saveWaterUsageSettings('3.50', '1000', true),
      ),
      (
        name: 'readAppearanceSettings',
        hasValue: true,
        call: repo.readAppearanceSettings,
      ),
      (
        name: 'setThemeMode',
        hasValue: false,
        call: () => repo.setThemeMode(AppThemeModeEnum.system),
      ),
      (
        name: 'setDynamicColor',
        hasValue: false,
        call: () => repo.setDynamicColor(true),
      ),
      (
        name: 'readAutoTaskSettings',
        hasValue: true,
        call: repo.readAutoTaskSettings,
      ),
      (
        name: 'setAutoTaskEnabled',
        hasValue: false,
        call: () => repo.setAutoTaskEnabled(true),
      ),
      (
        name: 'setAutoTaskTime',
        hasValue: false,
        call: () => repo.setAutoTaskTime(8, 30),
      ),
    ];

    test('data 场景', () async => _checkData(all(data)));
    test('error 场景', () async => _checkError(all(error)));
    test('slow 场景', () async => _checkSlow(all(slow)));

    test('readWaterUsageSettings data 字段符合预期', () async {
      final r = await data.readWaterUsageSettings();
      expect(r.valueOrNull?.amountYuan, '3.50');
    });
  });

  group('UpdateRepository', () {
    final data = FakeUpdateRepository(FakeScenario.data);
    final error = FakeUpdateRepository(FakeScenario.error);
    final slow = FakeUpdateRepository(FakeScenario.slow);

    List<_MethodCase> all(FakeUpdateRepository repo) => <_MethodCase>[
      (name: 'checkUpdate', hasValue: true, call: repo.checkUpdate),
      (name: 'readUpdatePolicy', hasValue: true, call: repo.readUpdatePolicy),
      (
        name: 'setUpdatePolicy',
        hasValue: false,
        call: () => repo.setUpdatePolicy(AutoUpdateCheckEnum.daily),
      ),
    ];

    test('data 场景', () async => _checkData(all(data)));
    test('error 场景', () async => _checkError(all(error)));
    test('slow 场景', () async => _checkSlow(all(slow)));

    test('checkUpdate data 字段符合预期', () async {
      final r = await data.checkUpdate();
      expect(r.valueOrNull?.availableVersion, '5.6.0');
    });
  });
}
