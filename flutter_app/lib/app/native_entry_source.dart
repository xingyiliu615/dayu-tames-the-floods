// 原生入口通道：Kotlin MainActivity ↔ Flutter。
//
// 冷启动：Flutter 主动 `takeInitialEntry`（MainActivity 暂存 Intent 参数）；
// 热启动：MainActivity.onNewIntent → 原生调用 `open`，这里转成事件流。
// 两边都失败时参数会留在原生 pendingEntry，下一次回前台再取（见 AppShell）。
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayu_zhishui/app/native_entry.dart';

abstract interface class NativeEntrySource {
  /// 取走冷启动暂存的路由参数（已消费则为 null）。
  Future<NativeEntry?> takeInitialEntry();

  /// 热启动（onNewIntent）推送的路由参数。
  Stream<NativeEntry> get entries;

  Future<void> dispose();
}

class PlatformNativeEntrySource implements NativeEntrySource {
  PlatformNativeEntrySource({MethodChannel? channel})
    : _channel = channel ?? defaultChannel {
    _channel.setMethodCallHandler(_onNativeCall);
  }

  static const MethodChannel defaultChannel = MethodChannel(
    'com.dayu.zhishui/native_entry',
  );

  static const String _takeInitialEntry = 'takeInitialEntry';
  static const String _open = 'open';

  final MethodChannel _channel;
  final StreamController<NativeEntry> _entries =
      StreamController<NativeEntry>.broadcast();

  @override
  Stream<NativeEntry> get entries => _entries.stream;

  @override
  Future<NativeEntry?> takeInitialEntry() async {
    try {
      final raw = await _channel.invokeMethod<Object?>(_takeInitialEntry);
      return NativeEntry.fromMap(raw);
    } on MissingPluginException {
      // 非 Android 平台（测试/桌面）没有对应实现，按无入口处理。
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> _onNativeCall(MethodCall call) async {
    if (call.method != _open) return;
    final entry = NativeEntry.fromMap(call.arguments);
    if (entry != null && !_entries.isClosed) _entries.add(entry);
  }

  @override
  Future<void> dispose() async {
    _channel.setMethodCallHandler(null);
    await _entries.close();
  }
}

final nativeEntrySourceProvider = Provider<NativeEntrySource>((ref) {
  final source = PlatformNativeEntrySource();
  ref.onDispose(source.dispose);
  return source;
});
