// 自动任务设置 view-model。
//
// 读取/保存、闹钟调度、精确闹钟与电池优化授权全部经 SettingsApi（Kotlin 侧沿用 AutoTasks），
// Dart 只持有展示状态与“待授权”判断所需的原生返回值，不复制调度规则。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/app_error.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/result.dart';
import 'package:water_widget/features/me/me_state.dart';
import 'package:water_widget/l10n/strings_me.dart';

final autoTaskControllerProvider =
    NotifierProvider<AutoTaskController, AutoTaskState>(AutoTaskController.new);

enum AutoTaskStatus { loading, error, data }

@immutable
class AutoTaskState {
  const AutoTaskState({
    this.status = AutoTaskStatus.loading,
    this.enabled = false,
    this.hour = 9,
    this.minute = 0,
    this.canScheduleExactAlarms = false,
    this.ignoringBatteryOptimizations = false,
    this.busy = false,
    this.error,
  });

  final AutoTaskStatus status;
  final bool enabled;
  final int hour;
  final int minute;
  final bool canScheduleExactAlarms;
  final bool ignoringBatteryOptimizations;
  final bool busy;
  final AppError? error;

  String get timeText => MeStrings.autoTaskTimeOf(hour, minute);

  /// 已开启但系统未授予精确闹钟权限：与旧版一样显示「待授权」并给出授权按钮。
  bool get needsExactAlarmPermission => enabled && !canScheduleExactAlarms;

  AutoTaskState copyWith({
    AutoTaskStatus? status,
    bool? enabled,
    int? hour,
    int? minute,
    bool? canScheduleExactAlarms,
    bool? ignoringBatteryOptimizations,
    bool? busy,
    AppError? error,
    bool clearError = false,
  }) {
    return AutoTaskState(
      status: status ?? this.status,
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      canScheduleExactAlarms:
          canScheduleExactAlarms ?? this.canScheduleExactAlarms,
      ignoringBatteryOptimizations:
          ignoringBatteryOptimizations ?? this.ignoringBatteryOptimizations,
      busy: busy ?? this.busy,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AutoTaskController extends Notifier<AutoTaskState> {
  bool _started = false;

  @override
  AutoTaskState build() => const AutoTaskState();

  void ensureLoaded() {
    if (_started) return;
    _started = true;
    scheduleMicrotask(() => unawaited(load()));
  }

  Future<void> load() async {
    state = state.copyWith(status: AutoTaskStatus.loading, clearError: true);
    final result = await ref
        .read(settingsRepositoryProvider)
        .readAutoTaskSettings();
    if (!ref.mounted) return;
    switch (result) {
      case Ok(:final value):
        state = state.copyWith(
          status: AutoTaskStatus.data,
          enabled: value.enabled,
          hour: value.hour,
          minute: value.minute,
          canScheduleExactAlarms: value.canScheduleExactAlarms,
          ignoringBatteryOptimizations: value.ignoringBatteryOptimizations,
          busy: false,
        );
      case Err(:final error):
        state = state.copyWith(
          status: AutoTaskStatus.error,
          error: error,
          busy: false,
        );
    }
  }

  /// 从系统设置页返回后重新读取授权状态（对应原 AutoTaskSettings 的 ON_RESUME）。
  Future<void> reloadQuietly() async {
    if (state.status != AutoTaskStatus.data) return;
    final result = await ref
        .read(settingsRepositoryProvider)
        .readAutoTaskSettings();
    if (!ref.mounted) return;
    if (result case Ok(:final value)) {
      state = state.copyWith(
        enabled: value.enabled,
        hour: value.hour,
        minute: value.minute,
        canScheduleExactAlarms: value.canScheduleExactAlarms,
        ignoringBatteryOptimizations: value.ignoringBatteryOptimizations,
      );
    }
  }

  Future<MeActionResult> setEnabled(bool enabled) async {
    if (state.busy) return const MeActionResult();
    state = state.copyWith(enabled: enabled, busy: true, clearError: true);
    final result = await ref
        .read(settingsRepositoryProvider)
        .setAutoTaskEnabled(enabled);
    if (!ref.mounted) return const MeActionResult();
    switch (result) {
      case Ok():
        state = state.copyWith(busy: false);
        // 开启时 Kotlin 会申请通知权限，授权结果不回传；重新读取以更新「待授权」。
        unawaited(reloadQuietly());
        return const MeActionResult();
      case Err(:final error):
        state = state.copyWith(enabled: !enabled, busy: false, error: error);
        return MeActionResult(
          message: '${MeStrings.autoTaskSaveFailed}${error.message}',
          isError: true,
        );
    }
  }

  Future<MeActionResult> setTime(int hour, int minute) async {
    if (state.busy) return const MeActionResult();
    final previousHour = state.hour;
    final previousMinute = state.minute;
    state = state.copyWith(hour: hour, minute: minute, busy: true);
    final result = await ref
        .read(settingsRepositoryProvider)
        .setAutoTaskTime(hour, minute);
    if (!ref.mounted) return const MeActionResult();
    switch (result) {
      case Ok():
        state = state.copyWith(busy: false);
        return const MeActionResult(message: MeStrings.autoTaskTimeSaved);
      case Err(:final error):
        state = state.copyWith(
          hour: previousHour,
          minute: previousMinute,
          busy: false,
          error: error,
        );
        return MeActionResult(
          message: '${MeStrings.autoTaskSaveFailed}${error.message}',
          isError: true,
        );
    }
  }

  Future<MeActionResult> openExactAlarmSettings() async {
    final result = await ref
        .read(settingsRepositoryProvider)
        .openExactAlarmSettings();
    if (!ref.mounted) return const MeActionResult();
    return switch (result) {
      Ok() => const MeActionResult(),
      Err(:final error) => MeActionResult(
        message: '${MeStrings.autoTaskOpenSettingsFailed}${error.message}',
        isError: true,
      ),
    };
  }

  Future<MeActionResult> openBatteryOptimizationSettings() async {
    final result = await ref
        .read(settingsRepositoryProvider)
        .openBatteryOptimizationSettings();
    if (!ref.mounted) return const MeActionResult();
    return switch (result) {
      Ok() => const MeActionResult(),
      Err(:final error) => MeActionResult(
        message: '${MeStrings.autoTaskOpenSettingsFailed}${error.message}',
        isError: true,
      ),
    };
  }
}
