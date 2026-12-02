import 'dart:async' show StreamSubscription;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/app_error.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/result.dart';

/// Debug 用 Bridge Playground：逐个触发 Pigeon 通道接口并展示结果。
///
/// 会话 9 移除。
class BridgePlayground extends ConsumerStatefulWidget {
  const BridgePlayground({super.key});

  @override
  ConsumerState<BridgePlayground> createState() => _BridgePlaygroundState();
}

class _BridgePlaygroundState extends ConsumerState<BridgePlayground> {
  final Map<String, String> _results = {};
  final Set<String> _loading = {};
  final Map<String, StreamSubscription<dynamic>> _subs = {};
  final Map<String, String> _streamEvents = {};

  @override
  void dispose() {
    for (final s in _subs.values) {
      s.cancel();
    }
    super.dispose();
  }

  // ============================ 执行与渲染辅助 ============================

  Future<void> _execute(
    String key,
    Future<Result<dynamic>> Function() action,
  ) async {
    setState(() {
      _loading.add(key);
      _results.remove(key);
    });
    Result<dynamic> r;
    try {
      r = await action();
    } on Exception catch (e) {
      r = Err<dynamic>(
        AppError(AppErrorCode.invalidInput, '参数错误：$e', 'INVALID_INPUT'),
      );
    }
    if (!mounted) return;
    setState(() {
      _loading.remove(key);
      _results[key] = _format(r);
    });
  }

  Future<void> _runRead(
    String key,
    Future<Result<dynamic>> Function() action,
  ) =>
      _execute(key, action);

  Future<void> _runReadInput(
    String key,
    List<String> fields,
    Future<Result<dynamic>> Function(List<String>) action,
  ) async {
    final args = await _collectInputs(fields);
    if (args == null) return;
    await _execute(key, () => action(args));
  }

  Future<void> _runEffect(
    String key,
    String label,
    List<String> fields,
    Future<Result<dynamic>> Function(List<String>) action,
  ) async {
    var args = const <String>[];
    if (fields.isNotEmpty) {
      final collected = await _collectInputs(fields);
      if (collected == null) return;
      args = collected;
    }
    final ok = await _confirm(label);
    if (!ok) return;
    await _execute(key, () => action(args));
  }

  Future<List<String>?> _collectInputs(List<String> fields) =>
      showDialog<List<String>>(
        context: context,
        builder: (_) => _InputDialog(title: '输入参数', fields: fields),
      );

  Future<bool> _confirm(String label) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认操作'),
        content: Text(label),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('确认'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  String _format(Result<dynamic> r) {
    if (r.isOk) {
      final v = r.valueOrNull;
      return v == null ? 'Ok' : 'Ok: ${_describe(v)}';
    }
    final e = r.errorOrNull;
    return 'Err(${e?.code.name}): ${e?.message}';
  }

  /// 展示脱敏/已格式化内容；`Captcha` 只展示字节数，避免大段图片字节。
  String _describe(Object? v) {
    if (v is Captcha) {
      return 'Captcha(bytes: ${v.bytes.length})';
    }
    return '$v';
  }

  void _subscribe(String key, Stream<dynamic> Function() open) {
    if (_subs.containsKey(key)) return;
    final sub = open().listen(
      (event) {
        if (!mounted) return;
        setState(() => _streamEvents[key] = _describe(event));
      },
      onError: (Object e) {
        if (!mounted) return;
        setState(() => _streamEvents[key] = '错误：$e');
      },
    );
    setState(() => _subs[key] = sub);
  }

  Future<void> _cancelSub(String key) async {
    final sub = _subs.remove(key);
    if (sub != null) {
      await sub.cancel();
    }
    if (mounted) setState(() {});
  }

  // ============================ 按钮构造 ============================

  Widget _readButton(
    String key,
    String label,
    Future<Result<dynamic>> Function() action,
  ) =>
      _resultTile(key, label, () => _runRead(key, action));

  Widget _readInputButton(
    String key,
    String label,
    List<String> fields,
    Future<Result<dynamic>> Function(List<String>) action,
  ) =>
      _resultTile(key, label, () => _runReadInput(key, fields, action));

  Widget _effectButton(
    String key,
    String label,
    List<String> fields,
    Future<Result<dynamic>> Function(List<String>) action,
  ) =>
      _resultTile(key, label, () => _runEffect(key, label, fields, action));

  Widget _resultTile(String key, String label, Future<void> Function() handler) {
    final loading = _loading.contains(key);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(label)),
              ElevatedButton(
                onPressed: loading
                    ? null
                    : () async {
                        await handler();
                      },
                child: Text(loading ? '加载中…' : '执行'),
              ),
            ],
          ),
          if (_results[key] != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(_results[key]!),
            ),
        ],
      ),
    );
  }

  Widget _streamTile(
    String key,
    String label,
    Stream<dynamic> Function() open,
  ) {
    final subscribed = _subs.containsKey(key);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(label)),
              ElevatedButton(
                onPressed: subscribed ? null : () => _subscribe(key, open),
                child: const Text('订阅'),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: subscribed
                    ? () async {
                        await _cancelSub(key);
                      }
                    : null,
                child: const Text('取消订阅'),
              ),
            ],
          ),
          if (_streamEvents[key] != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(_streamEvents[key]!),
            )
          else if (subscribed)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('等待事件…'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bridge Playground')),
      body: ListView(
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text('会话 9 移除'),
          ),
          const _SectionHeader('只读接口'),
          _readButton(
            'listAccounts',
            'listAccounts',
            () => ref.read(accountRepositoryProvider).listAccounts(),
          ),
          _readButton(
            'dashboardSummary',
            'dashboardSummary',
            () => ref.read(accountRepositoryProvider).dashboardSummary(),
          ),
          _readButton(
            'loadWallets',
            'loadWallets',
            () => ref.read(walletRepositoryProvider).loadWallets(),
          ),
          _readInputButton(
            'loadRechargeProducts',
            'loadRechargeProducts',
            const ['endpointId'],
            (a) => ref.read(walletRepositoryProvider).loadRechargeProducts(a[0]),
          ),
          _readButton(
            'loadAvailableScore',
            'loadAvailableScore',
            () => ref.read(walletRepositoryProvider).loadAvailableScore(),
          ),
          _readButton(
            'currentTaskRun',
            'currentTaskRun',
            () => ref.read(taskRepositoryProvider).currentTaskRun(),
          ),
          _readButton(
            'refreshRecentWaterBills',
            'refreshRecentWaterBills',
            () => ref.read(statsRepositoryProvider).refreshRecentWaterBills(),
          ),
          _readInputButton(
            'loadBills',
            'loadBills',
            const ['accountId', 'page(int)'],
            (a) => ref
                .read(statsRepositoryProvider)
                .loadBills(a[0], int.parse(a[1])),
          ),
          _readButton(
            'readWaterUsageSettings',
            'readWaterUsageSettings',
            () => ref.read(settingsRepositoryProvider).readWaterUsageSettings(),
          ),
          _readButton(
            'readAppearanceSettings',
            'readAppearanceSettings',
            () => ref.read(settingsRepositoryProvider).readAppearanceSettings(),
          ),
          _readButton(
            'readAutoTaskSettings',
            'readAutoTaskSettings',
            () => ref.read(settingsRepositoryProvider).readAutoTaskSettings(),
          ),
          _readButton(
            'checkUpdate',
            'checkUpdate',
            () => ref.read(updateRepositoryProvider).checkUpdate(),
          ),
          _readButton(
            'readUpdatePolicy',
            'readUpdatePolicy',
            () => ref.read(updateRepositoryProvider).readUpdatePolicy(),
          ),
          _readButton(
            'isRiskConfirmed',
            'isRiskConfirmed',
            () => ref.read(taskRepositoryProvider).isRiskConfirmed(),
          ),
          _readInputButton(
            'loadCaptcha',
            'loadCaptcha',
            const ['phone'],
            (a) => ref.read(loginRepositoryProvider).loadCaptcha(a[0]),
          ),
          _readInputButton(
            'inspectToken',
            'inspectToken',
            const ['token', 'expectedPhone'],
            (a) => ref
                .read(loginRepositoryProvider)
                .inspectToken(a[0], a[1]),
          ),
          _readInputButton(
            'loadBillPayment',
            'loadBillPayment',
            const ['accountId', 'billId'],
            (a) =>
                ref.read(statsRepositoryProvider).loadBillPayment(a[0], a[1]),
          ),
          const Divider(),
          const _SectionHeader('有副作用的接口'),
          _effectButton(
            'sendSms',
            'sendSms',
            const ['phone', 'graphCode', 'captchaKey'],
            (a) => ref
                .read(loginRepositoryProvider)
                .sendSms(a[0], a[1], a[2]),
          ),
          _effectButton(
            'login',
            'login',
            const ['phone', 'smsCode', 'platform(app|alipay)'],
            (a) => ref
                .read(loginRepositoryProvider)
                .login(a[0], a[1], _parseLoginPlatform(a[2])),
          ),
          _effectButton(
            'setCurrentAccount',
            'setCurrentAccount',
            const ['accountId'],
            (a) => ref.read(accountRepositoryProvider).setCurrentAccount(a[0]),
          ),
          _effectButton(
            'checkLoginStatus',
            'checkLoginStatus',
            const ['accountId'],
            (a) => ref.read(accountRepositoryProvider).checkLoginStatus(a[0]),
          ),
          _effectButton(
            'deleteAccount',
            'deleteAccount',
            const ['accountId'],
            (a) => ref.read(accountRepositoryProvider).deleteAccount(a[0]),
          ),
          _effectButton(
            'copyTokenToClipboard',
            'copyTokenToClipboard',
            const ['accountId', 'app(bool)'],
            (a) => ref
                .read(accountRepositoryProvider)
                .copyTokenToClipboard(a[0], _parseBool(a[1])),
          ),
          _effectButton(
            'syncFavoriteDevices',
            'syncFavoriteDevices',
            const [],
            (a) => ref.read(deviceRepositoryProvider).syncFavoriteDevices(),
          ),
          _effectButton(
            'addDevice',
            'addDevice',
            const ['rawDeviceId'],
            (a) => ref.read(deviceRepositoryProvider).addDevice(a[0]),
          ),
          _effectButton(
            'editDeviceAlias',
            'editDeviceAlias',
            const ['deviceId', 'alias'],
            (a) =>
                ref.read(deviceRepositoryProvider).editDeviceAlias(a[0], a[1]),
          ),
          _effectButton(
            'removeDevice',
            'removeDevice',
            const ['deviceId'],
            (a) => ref.read(deviceRepositoryProvider).removeDevice(a[0]),
          ),
          _effectButton(
            'selectControlCenterDevice',
            'selectControlCenterDevice',
            const ['deviceId'],
            (a) =>
                ref.read(deviceRepositoryProvider).selectControlCenterDevice(a[0]),
          ),
          _effectButton(
            'startDevice',
            'startDevice',
            const ['deviceId'],
            (a) => ref.read(deviceRepositoryProvider).startDevice(a[0]),
          ),
          _effectButton(
            'stopDevice',
            'stopDevice',
            const ['deviceId'],
            (a) => ref.read(deviceRepositoryProvider).stopDevice(a[0]),
          ),
          _effectButton(
            'scanDevice',
            'scanDevice',
            const [],
            (a) => ref.read(scanRepositoryProvider).scanDevice(),
          ),
          _effectButton(
            'exchangeScore',
            'exchangeScore',
            const ['endpointId', 'score(int)'],
            (a) => ref
                .read(walletRepositoryProvider)
                .exchangeScore(a[0], int.parse(a[1])),
          ),
          _effectButton(
            'startRecharge',
            'startRecharge',
            const ['endpointId', 'ownerId', 'productId'],
            (a) => ref
                .read(walletRepositoryProvider)
                .startRecharge(a[0], a[1], a[2]),
          ),
          _effectButton(
            'checkRecharge',
            'checkRecharge',
            const ['orderId'],
            (a) => ref.read(walletRepositoryProvider).checkRecharge(a[0]),
          ),
          _effectButton(
            'confirmRisk',
            'confirmRisk',
            const [],
            (a) => ref.read(taskRepositoryProvider).confirmRisk(),
          ),
          _effectButton(
            'startTasks',
            'startTasks',
            const [],
            (a) => ref.read(taskRepositoryProvider).startTasks(),
          ),
          _effectButton(
            'saveWaterUsageSettings',
            'saveWaterUsageSettings',
            const ['amountYuan', 'volumeMl', 'visible(bool)'],
            (a) => ref
                .read(settingsRepositoryProvider)
                .saveWaterUsageSettings(a[0], a[1], _parseBool(a[2])),
          ),
          _effectButton(
            'setThemeMode',
            'setThemeMode',
            const ['mode(system|light|dark)'],
            (a) => ref
                .read(settingsRepositoryProvider)
                .setThemeMode(_parseThemeMode(a[0])),
          ),
          _effectButton(
            'setDynamicColor',
            'setDynamicColor',
            const ['enabled(bool)'],
            (a) => ref
                .read(settingsRepositoryProvider)
                .setDynamicColor(_parseBool(a[0])),
          ),
          _effectButton(
            'setAutoTaskEnabled',
            'setAutoTaskEnabled',
            const ['enabled(bool)'],
            (a) => ref
                .read(settingsRepositoryProvider)
                .setAutoTaskEnabled(_parseBool(a[0])),
          ),
          _effectButton(
            'setAutoTaskTime',
            'setAutoTaskTime',
            const ['hour(int)', 'minute(int)'],
            (a) => ref
                .read(settingsRepositoryProvider)
                .setAutoTaskTime(int.parse(a[0]), int.parse(a[1])),
          ),
          _effectButton(
            'setUpdatePolicy',
            'setUpdatePolicy',
            const ['policy(off|onOpen|daily|weekly)'],
            (a) => ref
                .read(updateRepositoryProvider)
                .setUpdatePolicy(_parseUpdatePolicy(a[0])),
          ),
          const Divider(),
          const _SectionHeader('事件流'),
          _streamTile('stream.device', 'watchDeviceState', () => watchDeviceState()),
          _streamTile('stream.task', 'watchTaskRun', () => watchTaskRun()),
          _streamTile('stream.login', 'watchLoginStatus', () => watchLoginStatus()),
          _streamTile(
            'stream.update',
            'watchUpdateStatus',
            () => watchUpdateStatus(),
          ),
        ],
      ),
    );
  }
}

bool _parseBool(String s) =>
    s.toLowerCase() == 'true' || s == '1' || s.toLowerCase() == 'yes';

AppThemeModeEnum _parseThemeMode(String s) => AppThemeModeEnum.values
    .firstWhere((e) => e.name == s, orElse: () => AppThemeModeEnum.system);

LoginPlatformEnum _parseLoginPlatform(String s) => LoginPlatformEnum.values
    .firstWhere((e) => e.name == s, orElse: () => LoginPlatformEnum.app);

AutoUpdateCheckEnum _parseUpdatePolicy(String s) => AutoUpdateCheckEnum.values
    .firstWhere((e) => e.name == s, orElse: () => AutoUpdateCheckEnum.daily);

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      );
}

class _InputDialog extends StatefulWidget {
  const _InputDialog({required this.title, required this.fields});

  final String title;
  final List<String> fields;

  @override
  State<_InputDialog> createState() => _InputDialogState();
}

class _InputDialogState extends State<_InputDialog> {
  late final List<TextEditingController> _controllers =
      widget.fields.map((_) => TextEditingController()).toList();

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < widget.fields.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: _controllers[i],
                  decoration: InputDecoration(labelText: widget.fields[i]),
                ),
              ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context)
              .pop(_controllers.map((c) => c.text).toList()),
          child: const Text('确定'),
        ),
      ],
    );
  }
}
