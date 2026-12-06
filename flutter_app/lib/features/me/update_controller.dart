// 应用更新 view-model：版本号、更新源、自动检查策略、手动/自动检查与应用内下载/安装。
//
// 检查、下载、SHA-256 与 APK 身份校验全部在 Kotlin；Dart 只展示状态。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/me/me_state.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';

final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);

@immutable
class UpdateState {
  const UpdateState({
    this.version = '',
    this.policy = AutoUpdateCheckEnum.onOpen,
    this.source = UpdateSourceEnum.gitee,
    this.checking = false,
    this.statusText = MeStrings.updateStatusIdle,
    this.result,
    this.download,
  });

  final String version;
  final AutoUpdateCheckEnum policy;
  final UpdateSourceEnum source;
  final bool checking;

  /// 最近一次检查的状态文案（来自 Kotlin 的 status / 本地错误）。
  final String statusText;
  final UpdateCheckResult? result;

  /// 应用内下载/校验状态。
  final UpdateDownloadState? download;

  bool get hasVersion => version.isNotEmpty;

  bool get hasAvailable =>
      result != null && (result?.availableVersion.isNotEmpty ?? false);

  bool get downloading => download?.active == true;

  bool get downloadReady => download?.phase == 'ready';

  int get downloadProgress => download?.progress ?? 0;

  String get downloadPhase => download?.phase ?? 'idle';

  String get downloadMessage => download?.message ?? '';

  String get subtitle {
    if (checking) return MeStrings.updateChecking;
    if (statusText.isNotEmpty) return statusText;
    return hasVersion
        ? MeStrings.updateVersionLabel(version)
        : MeStrings.updateCheck;
  }

  UpdateState copyWith({
    String? version,
    AutoUpdateCheckEnum? policy,
    UpdateSourceEnum? source,
    bool? checking,
    String? statusText,
    UpdateCheckResult? result,
    UpdateDownloadState? download,
    bool clearResult = false,
    bool clearDownload = false,
  }) {
    return UpdateState(
      version: version ?? this.version,
      policy: policy ?? this.policy,
      source: source ?? this.source,
      checking: checking ?? this.checking,
      statusText: statusText ?? this.statusText,
      result: clearResult ? null : (result ?? this.result),
      download: clearDownload ? null : (download ?? this.download),
    );
  }
}

class UpdateController extends Notifier<UpdateState> {
  StreamSubscription<UpdateCheckResult>? _statusSubscription;
  StreamSubscription<UpdateDownloadState>? _downloadSubscription;
  bool _started = false;

  @override
  UpdateState build() {
    final repository = ref.watch(updateRepositoryProvider);
    _statusSubscription = repository.watchStatus().listen(
      _onStatus,
      onError: (Object _) {},
    );
    _downloadSubscription = repository.watchDownload().listen(
      _onDownload,
      onError: (Object _) {},
    );
    ref.onDispose(() {
      _statusSubscription?.cancel();
      _statusSubscription = null;
      _downloadSubscription?.cancel();
      _downloadSubscription = null;
    });
    return const UpdateState();
  }

  void ensureLoaded() {
    if (_started) return;
    _started = true;
    scheduleMicrotask(() => unawaited(load()));
  }

  Future<void> load() async {
    final repository = ref.read(updateRepositoryProvider);
    final versionResult = await repository.appVersion();
    final policyResult = await repository.readUpdatePolicy();
    final sourceResult = await repository.readUpdateSource();
    if (!ref.mounted) return;
    state = state.copyWith(
      version: versionResult.valueOrNull ?? state.version,
      policy: policyResult.valueOrNull ?? state.policy,
      source: sourceResult.valueOrNull ?? state.source,
    );
  }

  /// 手动检查；成功返回结果（页面据此弹出「发现新版本」），失败返回 null。
  Future<UpdateCheckResult?> check() async {
    if (state.checking) return null;
    state = state.copyWith(
      checking: true,
      statusText: MeStrings.updateChecking,
      clearResult: true,
    );
    final result = await ref.read(updateRepositoryProvider).checkUpdate();
    if (!ref.mounted) return null;
    switch (result) {
      case Ok(:final value):
        state = state.copyWith(
          checking: false,
          statusText: value.status,
          result: value,
        );
        return value;
      case Err(:final error):
        state = state.copyWith(
          checking: false,
          statusText: '${MeStrings.updateFailed}${error.message}',
        );
        return null;
    }
  }

  /// 自动检查：频率判断在 Kotlin，未到期不发起网络请求。
  Future<UpdateCheckResult?> checkIfDue() async {
    final result = await ref.read(updateRepositoryProvider).checkUpdateIfDue();
    if (!ref.mounted) return null;
    final check = result.valueOrNull;
    if (check == null || !check.checked) return null;
    final value = check.result;
    if (value == null) {
      // 到期但检查失败：沿用原自动检查的状态文案（不弹错误对话框）。
      state = state.copyWith(
        checking: false,
        statusText: MeStrings.updateCheckFailed,
      );
      return null;
    }
    state = state.copyWith(
      checking: false,
      statusText: value.status,
      result: value,
    );
    return value;
  }

  Future<MeActionResult> setPolicy(AutoUpdateCheckEnum policy) async {
    final result = await ref
        .read(updateRepositoryProvider)
        .setUpdatePolicy(policy);
    if (!ref.mounted) return const MeActionResult();
    if (result case Err(:final error)) {
      return MeActionResult(
        message: '${MeStrings.updateFailed}${error.message}',
        isError: true,
      );
    }
    state = state.copyWith(policy: policy);
    return const MeActionResult(message: MeStrings.updatePolicySaved);
  }

  Future<MeActionResult> setSource(UpdateSourceEnum source) async {
    final result = await ref
        .read(updateRepositoryProvider)
        .setUpdateSource(source);
    if (!ref.mounted) return const MeActionResult();
    if (result case Err(:final error)) {
      return MeActionResult(
        message: '${MeStrings.updateFailed}${error.message}',
        isError: true,
      );
    }
    state = state.copyWith(source: source);
    return const MeActionResult(message: MeStrings.updateSourceSaved);
  }

  /// 开始应用内下载；结果与进度经 watchDownload 推送。
  Future<MeActionResult> startDownload() async {
    final result = state.result;
    if (result == null ||
        result.downloadUrl.isEmpty ||
        result.sha256Url.isEmpty) {
      return const MeActionResult(
        message: MeStrings.updateDownloadUnavailable,
        isError: true,
      );
    }
    state = state.copyWith(clearDownload: true);
    final outcome = await ref
        .read(updateRepositoryProvider)
        .startUpdateDownload(
          result.downloadUrl,
          result.sha256Url,
          result.availableVersion,
        );
    if (!ref.mounted) return const MeActionResult();
    if (outcome case Err(:final error)) {
      return MeActionResult(message: error.message, isError: true);
    }
    return const MeActionResult();
  }

  Future<MeActionResult> cancelDownload() async {
    final result = await ref
        .read(updateRepositoryProvider)
        .cancelUpdateDownload();
    if (!ref.mounted) return const MeActionResult();
    if (result case Err(:final error)) {
      return MeActionResult(message: error.message, isError: true);
    }
    return const MeActionResult(message: MeStrings.updateDownloadCancelled);
  }

  Future<MeActionResult> install() async {
    final result = await ref.read(updateRepositoryProvider).installUpdate();
    if (!ref.mounted) return const MeActionResult();
    if (result case Err(:final error)) {
      return MeActionResult(message: error.message, isError: true);
    }
    return const MeActionResult(message: MeStrings.updateInstallOpened);
  }

  Future<MeActionResult> openInstallSettings() async {
    final result = await ref
        .read(updateRepositoryProvider)
        .openInstallPermissionSettings();
    if (!ref.mounted) return const MeActionResult();
    if (result case Err(:final error)) {
      return MeActionResult(message: error.message, isError: true);
    }
    return const MeActionResult();
  }

  Future<MeActionResult> openUrl(String url) async {
    if (url.isEmpty) return const MeActionResult();
    final result = await ref
        .read(updateRepositoryProvider)
        .openExternalUrl(url);
    if (!ref.mounted) return const MeActionResult();
    if (result case Err(:final error)) {
      return MeActionResult(message: error.message, isError: true);
    }
    return const MeActionResult();
  }

  void _onStatus(UpdateCheckResult value) {
    if (!ref.mounted) return;
    state = state.copyWith(
      checking: false,
      statusText: value.status,
      result: value,
    );
  }

  void _onDownload(UpdateDownloadState value) {
    if (!ref.mounted) return;
    state = state.copyWith(download: value);
  }
}
