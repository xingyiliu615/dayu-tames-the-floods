// 首页视图状态：四种状态（加载 / 空 / 错误 / 数据）+ 设备进行中状态 + 登录失效。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';

enum HomeStatus {
  /// 首次加载，无数据。
  loading,

  /// 加载失败且无上一次数据。
  error,

  /// 未登录 / 无账号。
  empty,

  /// 登录失效（含服务端返回 AUTH_EXPIRED）。
  authExpired,

  /// 有数据。
  data,
}

/// 一次成功加载的聚合数据。
@immutable
class HomeData {
  const HomeData({
    required this.dashboard,
    required this.maskedAccount,
    this.currentAccountId = '',
    required this.devices,
    this.deviceSyncError,
  });

  final DashboardSummary dashboard;

  /// 当前账号脱敏手机号；未知时为空串（只用只读标签展示）。
  final String maskedAccount;

  /// 当前账号的不透明 accountId；用于过滤设备状态事件。
  final String currentAccountId;

  /// 设备同步成功时的列表；失败时回退到 [dashboard] 的本地设备。
  final List<DeviceInfo> devices;

  /// 设备同步失败（非致命）：页面保留额度/统计并提示。
  final AppError? deviceSyncError;
}

/// 设备操作结果：页面据此展示 Snackbar（成功/失败/可撤销）。
@immutable
class HomeActionResult {
  const HomeActionResult({
    this.message = '',
    this.isError = false,
    this.canUndo = false,
    this.canForceEnd = false,
    this.retryDeviceId = '',
  });

  final String message;
  final bool isError;
  final bool canUndo;

  /// 停止失败/显示与原生会话不一致时，页面可提供「结束本次监测」兜底。
  final bool canForceEnd;

  /// 启动遇到 ALREADY_RUNNING 时，结束旧监测后要重试的设备号；空串表示不重试。
  final String retryDeviceId;
}

@immutable
class HomeState {
  const HomeState({
    this.status = HomeStatus.loading,
    this.dashboard,
    this.maskedAccount = '',
    this.currentAccountId = '',
    this.devices = const <DeviceInfo>[],
    this.error,
    this.deviceError,
    this.pendingStart = const <String>{},
    this.pendingStop = const <String>{},
    this.control,
    this.otherAccountRunning = false,
  });

  final HomeStatus status;
  final DashboardSummary? dashboard;
  final String maskedAccount;
  final String currentAccountId;
  final List<DeviceInfo> devices;

  /// 页面级错误：`status == error` 时为失败原因；有数据时表示最近一次刷新失败。
  final AppError? error;

  /// 设备区非致命错误（设备同步失败）。
  final AppError? deviceError;

  /// 正在发起启动/停止请求的设备（防止重复点击）。
  final Set<String> pendingStart;
  final Set<String> pendingStop;

  /// 最近一次原生设备状态事件。
  final DeviceControlState? control;

  /// 原生会话属于另一个账号；当前账号首页不显示运行态，但提示用户切回。
  final bool otherAccountRunning;

  bool get hasData => dashboard != null;

  bool get hasAccount => dashboard?.hasAccount ?? false;

  bool get hasAppToken => dashboard?.hasAppToken ?? false;

  /// 是否拿到了积分接口的明确响应（网络失败时不弹“未开通”提示）。
  bool get pointsKnown => dashboard?.pointsKnown ?? false;

  /// 当前账号是否已有可用积分档案。
  bool get pointsEnabled => dashboard?.pointsEnabled ?? false;

  bool get isLoggedOut => status == HomeStatus.empty;

  bool get isAuthExpired => status == HomeStatus.authExpired;

  bool get hasRefreshError => status == HomeStatus.data && error != null;

  bool isRunning(String deviceId) =>
      control != null &&
      control!.active &&
      !control!.starting &&
      control!.deviceId == deviceId;

  bool isStarting(String deviceId) =>
      pendingStart.contains(deviceId) ||
      (control != null &&
          control!.active &&
          control!.starting &&
          control!.deviceId == deviceId);

  bool isStopping(String deviceId) => pendingStop.contains(deviceId);

  bool isBusy(String deviceId) => isStarting(deviceId) || isStopping(deviceId);

  HomeState copyWith({
    HomeStatus? status,
    DashboardSummary? dashboard,
    String? maskedAccount,
    String? currentAccountId,
    List<DeviceInfo>? devices,
    AppError? error,
    bool clearError = false,
    AppError? deviceError,
    bool clearDeviceError = false,
    Set<String>? pendingStart,
    Set<String>? pendingStop,
    DeviceControlState? control,
    bool clearControl = false,
    bool? otherAccountRunning,
  }) {
    return HomeState(
      status: status ?? this.status,
      dashboard: dashboard ?? this.dashboard,
      maskedAccount: maskedAccount ?? this.maskedAccount,
      currentAccountId: currentAccountId ?? this.currentAccountId,
      devices: devices ?? this.devices,
      error: clearError ? null : (error ?? this.error),
      deviceError: clearDeviceError ? null : (deviceError ?? this.deviceError),
      pendingStart: pendingStart ?? this.pendingStart,
      pendingStop: pendingStop ?? this.pendingStop,
      control: clearControl ? null : (control ?? this.control),
      otherAccountRunning: otherAccountRunning ?? this.otherAccountRunning,
    );
  }
}
