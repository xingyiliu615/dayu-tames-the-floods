// 水量显示与兑换比例 view-model。
//
// 读取、保存与数值校验全部经 SettingsApi（Kotlin 侧沿用 WaterUsageSettings 的校验与文案），
// Dart 只持有表单显示状态，不复制校验规则。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/me/me_state.dart';
import 'package:dayu_zhishui/l10n/strings_me.dart';

final waterUsageControllerProvider =
    NotifierProvider<WaterUsageController, WaterUsageState>(
      WaterUsageController.new,
    );

enum WaterUsageStatus { loading, error, data }

@immutable
class WaterUsageState {
  const WaterUsageState({
    this.status = WaterUsageStatus.loading,
    this.visible = true,
    this.amountYuan = '',
    this.volumeMl = '',
    this.formRevision = 0,
    this.saving = false,
    this.error,
    this.saveError,
  });

  final WaterUsageStatus status;

  /// 「显示预估水量」开关（保存前只影响本页）。
  final bool visible;

  /// 表单当前值（金额元 / 水量 ml）。
  final String amountYuan;
  final String volumeMl;

  /// 表单整体重置信号（加载完成、恢复默认时自增，页面据此重建输入框）。
  final int formRevision;
  final bool saving;
  final AppError? error;

  /// 来自 SettingsApi 的校验/保存错误文案。
  final String? saveError;

  WaterUsageState copyWith({
    WaterUsageStatus? status,
    bool? visible,
    String? amountYuan,
    String? volumeMl,
    int? formRevision,
    bool? saving,
    AppError? error,
    bool clearError = false,
    String? saveError,
    bool clearSaveError = false,
  }) {
    return WaterUsageState(
      status: status ?? this.status,
      visible: visible ?? this.visible,
      amountYuan: amountYuan ?? this.amountYuan,
      volumeMl: volumeMl ?? this.volumeMl,
      formRevision: formRevision ?? this.formRevision,
      saving: saving ?? this.saving,
      error: clearError ? null : (error ?? this.error),
      saveError: clearSaveError ? null : (saveError ?? this.saveError),
    );
  }
}

class WaterUsageController extends Notifier<WaterUsageState> {
  /// 恢复默认比例：0.16 元 ↔ 500 ml（沿用原 WaterUsageSettingsDialog 的按钮值）。
  static const String defaultAmountYuan = '0.16';
  static const String defaultVolumeMl = '500';

  bool _started = false;

  @override
  WaterUsageState build() => const WaterUsageState();

  void ensureLoaded() {
    if (_started) return;
    _started = true;
    scheduleMicrotask(() => unawaited(load()));
  }

  Future<void> load() async {
    state = state.copyWith(status: WaterUsageStatus.loading, clearError: true);
    final result = await ref
        .read(settingsRepositoryProvider)
        .readWaterUsageSettings();
    if (!ref.mounted) return;
    switch (result) {
      case Ok(:final value):
        state = state.copyWith(
          status: WaterUsageStatus.data,
          visible: value.visible,
          amountYuan: value.amountYuan,
          volumeMl: value.volumeMl,
          formRevision: state.formRevision + 1,
          clearSaveError: true,
        );
      case Err(:final error):
        state = state.copyWith(status: WaterUsageStatus.error, error: error);
    }
  }

  void setVisible(bool visible) {
    state = state.copyWith(visible: visible, clearSaveError: true);
  }

  void setAmount(String value) {
    state = state.copyWith(amountYuan: value, clearSaveError: true);
  }

  void setVolume(String value) {
    state = state.copyWith(volumeMl: value, clearSaveError: true);
  }

  void restoreDefaults() {
    state = state.copyWith(
      amountYuan: defaultAmountYuan,
      volumeMl: defaultVolumeMl,
      formRevision: state.formRevision + 1,
      clearSaveError: true,
    );
  }

  Future<MeActionResult> save() async {
    if (state.saving) return const MeActionResult();
    state = state.copyWith(saving: true, clearSaveError: true);
    final result = await ref
        .read(settingsRepositoryProvider)
        .saveWaterUsageSettings(
          state.amountYuan.trim(),
          state.volumeMl.trim(),
          state.visible,
        );
    if (!ref.mounted) return const MeActionResult();
    switch (result) {
      case Ok():
        state = state.copyWith(saving: false);
        return const MeActionResult(message: MeStrings.waterSaved);
      case Err(:final error):
        state = state.copyWith(saving: false, saveError: error.message);
        return MeActionResult(
          message: '${MeStrings.waterSaveFailed}${error.message}',
          isError: true,
        );
    }
  }
}
