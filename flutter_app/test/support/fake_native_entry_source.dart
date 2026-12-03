import 'dart:async';

import 'package:water_widget/app/native_entry.dart';
import 'package:water_widget/app/native_entry_source.dart';

/// 测试用原生入口源：可预设冷启动参数，也可主动推送热启动事件。
class FakeNativeEntrySource implements NativeEntrySource {
  FakeNativeEntrySource({this.initial});

  NativeEntry? initial;
  final StreamController<NativeEntry> _controller =
      StreamController<NativeEntry>.broadcast();

  @override
  Stream<NativeEntry> get entries => _controller.stream;

  @override
  Future<NativeEntry?> takeInitialEntry() async {
    final entry = initial;
    initial = null;
    return entry;
  }

  void emit(NativeEntry entry) => _controller.add(entry);

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}
