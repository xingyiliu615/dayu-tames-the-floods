// 添加设备页视图状态与操作结果。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/data/app_error.dart';

enum AddDeviceSaveStatus { saved, duplicate, invalid, error }

@immutable
class AddDeviceOutcome {
  const AddDeviceOutcome({required this.message, required this.added});

  final String message;
  final bool added;
}

@immutable
class AddDeviceScanOutcome {
  const AddDeviceScanOutcome({
    this.deviceId = '',
    this.error = '',
    this.cancelled = false,
    this.permissionDenied = false,
  });

  final String deviceId;
  final String error;
  final bool cancelled;
  final bool permissionDenied;
}

@immutable
class AddDeviceSaveOutcome {
  const AddDeviceSaveOutcome({
    required this.status,
    this.message = '',
    this.deviceId = '',
  });

  final AddDeviceSaveStatus status;
  final String message;
  final String deviceId;

  bool get isSuccess =>
      status == AddDeviceSaveStatus.saved ||
      status == AddDeviceSaveStatus.duplicate;
}

@immutable
class AddDeviceState {
  const AddDeviceState({
    this.scanning = false,
    this.saving = false,
    this.inspecting = false,
    this.loadingDevices = false,
    this.deviceLoadFailed = false,
    this.deviceLoadError = '',
    this.previewDeviceId = '',
    this.duplicate = false,
    this.previewError = '',
    this.notice = '',
    this.error,
  });

  final bool scanning;
  final bool saving;
  final bool inspecting;
  final bool loadingDevices;
  final bool deviceLoadFailed;
  final String deviceLoadError;

  /// 原生 DeviceIdParser 解析后的设备编号（Dart 不自行解析）。
  final String previewDeviceId;
  final bool duplicate;
  final String previewError;
  final String notice;
  final AppError? error;

  bool get busy => scanning || saving;

  AddDeviceState copyWith({
    bool? scanning,
    bool? saving,
    bool? inspecting,
    bool? loadingDevices,
    bool? deviceLoadFailed,
    String? deviceLoadError,
    String? previewDeviceId,
    bool? duplicate,
    String? previewError,
    String? notice,
    AppError? error,
    bool clearError = false,
  }) {
    return AddDeviceState(
      scanning: scanning ?? this.scanning,
      saving: saving ?? this.saving,
      inspecting: inspecting ?? this.inspecting,
      loadingDevices: loadingDevices ?? this.loadingDevices,
      deviceLoadFailed: deviceLoadFailed ?? this.deviceLoadFailed,
      deviceLoadError: deviceLoadError ?? this.deviceLoadError,
      previewDeviceId: previewDeviceId ?? this.previewDeviceId,
      duplicate: duplicate ?? this.duplicate,
      previewError: previewError ?? this.previewError,
      notice: notice ?? this.notice,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
