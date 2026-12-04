// 添加设备页 view-model：设备列表同步、原生解析预览、扫码与保存。
//
// 设备编号解析（DeviceIdParser）、重复判断与写入账户全部在 Kotlin；本类只调用并展示结果。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';
import 'package:dayu_zhishui/data/providers.dart';
import 'package:dayu_zhishui/data/result.dart';
import 'package:dayu_zhishui/features/device_add/add_device_state.dart';
import 'package:dayu_zhishui/l10n/strings_device_add.dart';

final addDeviceControllerProvider =
    NotifierProvider.autoDispose<AddDeviceController, AddDeviceState>(
      AddDeviceController.new,
    );

class AddDeviceController extends Notifier<AddDeviceState> {
  bool _loadedDevices = false;

  @override
  AddDeviceState build() => const AddDeviceState();

  /// 页面首次进入时读取设备列表（失败不阻塞保存，只提示可能无法判断重复）。
  void ensureLoaded() {
    if (_loadedDevices) return;
    _loadedDevices = true;
    scheduleMicrotask(() => unawaited(loadDevices()));
  }

  Future<void> loadDevices() async {
    if (state.loadingDevices) return;
    state = state.copyWith(
      loadingDevices: true,
      deviceLoadFailed: false,
      deviceLoadError: '',
    );
    final result = await ref
        .read(deviceRepositoryProvider)
        .syncFavoriteDevices();
    if (!ref.mounted) return;
    switch (result) {
      case Ok():
        state = state.copyWith(
          loadingDevices: false,
          deviceLoadFailed: false,
          deviceLoadError: '',
        );
      case Err(:final error):
        state = state.copyWith(
          loadingDevices: false,
          deviceLoadFailed: true,
          deviceLoadError: error.message,
        );
    }
  }

  /// 原生解析预览：返回 false 表示输入无效。
  Future<bool> inspect(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) {
      state = state.copyWith(
        previewDeviceId: '',
        duplicate: false,
        previewError: '',
      );
      return false;
    }
    if (state.inspecting) return state.previewDeviceId.isNotEmpty;
    state = state.copyWith(inspecting: true, clearError: true);
    final result = await ref.read(deviceRepositoryProvider).inspectDevice(text);
    if (!ref.mounted) return false;
    state = state.copyWith(inspecting: false);
    switch (result) {
      case Ok(:final value):
        state = state.copyWith(
          previewDeviceId: value.deviceId,
          duplicate: value.duplicate,
          previewError: value.valid ? '' : value.error,
          notice: '',
        );
        return value.valid;
      case Err(:final error):
        state = state.copyWith(
          previewDeviceId: '',
          duplicate: false,
          previewError: error.message,
          error: error,
        );
        return false;
    }
  }

  Future<AddDeviceScanOutcome> scan() async {
    if (state.scanning) return const AddDeviceScanOutcome(cancelled: true);
    state = state.copyWith(scanning: true, clearError: true);
    final result = await ref.read(scanRepositoryProvider).scanDevice();
    if (!ref.mounted) return const AddDeviceScanOutcome(cancelled: true);
    state = state.copyWith(scanning: false);
    switch (result) {
      case Ok(:final value):
        return AddDeviceScanOutcome(
          deviceId: value.deviceId,
          error: value.error,
          cancelled: value.cancelled,
          permissionDenied: value.permissionDenied,
        );
      case Err(:final error):
        return AddDeviceScanOutcome(error: error.message);
    }
  }

  Future<void> openAppSettings() async {
    await ref.read(scanRepositoryProvider).openAppSettings();
  }

  Future<AddDeviceSaveOutcome> save(String raw) async {
    if (state.saving || state.scanning) {
      return const AddDeviceSaveOutcome(status: AddDeviceSaveStatus.error);
    }
    if (raw.trim().isEmpty) {
      return const AddDeviceSaveOutcome(
        status: AddDeviceSaveStatus.invalid,
        message: DeviceAddStrings.emptyInput,
      );
    }
    state = state.copyWith(saving: true, clearError: true, notice: '');
    final repository = ref.read(deviceRepositoryProvider);
    final inspection = await repository.inspectDevice(raw);
    if (!ref.mounted) {
      return const AddDeviceSaveOutcome(status: AddDeviceSaveStatus.error);
    }
    switch (inspection) {
      case Err(:final error):
        state = state.copyWith(saving: false, error: error);
        return AddDeviceSaveOutcome(
          status: AddDeviceSaveStatus.error,
          message: error.message,
        );
      case Ok(:final value):
        if (!value.valid) {
          state = state.copyWith(
            saving: false,
            previewDeviceId: '',
            duplicate: false,
            previewError: value.error,
          );
          return AddDeviceSaveOutcome(
            status: AddDeviceSaveStatus.invalid,
            message: value.error,
          );
        }
        final addResult = await repository.addDevice(raw);
        if (!ref.mounted) {
          return const AddDeviceSaveOutcome(status: AddDeviceSaveStatus.error);
        }
        switch (addResult) {
          case Err(:final error):
            state = state.copyWith(saving: false, error: error);
            return AddDeviceSaveOutcome(
              status: AddDeviceSaveStatus.error,
              message: error.message,
            );
          case Ok<DeviceAddResult>(value: final added):
            state = state.copyWith(
              saving: false,
              previewDeviceId: value.deviceId,
              duplicate: value.duplicate,
            );
            return AddDeviceSaveOutcome(
              status: value.duplicate
                  ? AddDeviceSaveStatus.duplicate
                  : AddDeviceSaveStatus.saved,
              message: value.duplicate
                  ? DeviceAddStrings.duplicateSaved
                  : (added.message.isNotEmpty
                        ? added.message
                        : DeviceAddStrings.saved),
              deviceId: value.deviceId,
            );
        }
    }
  }
}
