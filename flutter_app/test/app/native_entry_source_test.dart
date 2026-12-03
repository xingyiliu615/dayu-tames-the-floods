import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:water_widget/app/native_entry.dart';
import 'package:water_widget/app/native_entry_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger = TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger;

  test('takeInitialEntry 解析冷启动参数并消费一次', () async {
    const channel = MethodChannel('test/native_entry/initial');
    var calls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls++;
      expect(call.method, 'takeInitialEntry');
      return calls == 1
          ? <String, Object?>{'route': 'tasks', 'waterRecovery': true}
          : null;
    });
    final source = PlatformNativeEntrySource(channel: channel);
    addTearDown(source.dispose);

    final first = await source.takeInitialEntry();
    expect(first?.target, NativeEntryTarget.tasks);
    expect(first?.waterRecovery, isTrue);

    final second = await source.takeInitialEntry();
    expect(second, isNull);
  });

  test('未注册原生实现时返回空而不是抛错', () async {
    const channel = MethodChannel('test/native_entry/empty');
    messenger.setMockMethodCallHandler(channel, (call) async => null);
    final source = PlatformNativeEntrySource(channel: channel);
    addTearDown(source.dispose);

    expect(await source.takeInitialEntry(), isNull);
  });

  test('原生 open 调用转为事件流', () async {
    const channel = MethodChannel('test/native_entry/open');
    final source = PlatformNativeEntrySource(channel: channel);
    addTearDown(source.dispose);
    final received = source.entries.first;

    final data = const StandardMethodCodec().encodeMethodCall(
      const MethodCall('open', <String, Object?>{'route': 'me'}),
    );
    await messenger.handlePlatformMessage(channel.name, data, (_) {});

    final entry = await received;
    expect(entry.target, NativeEntryTarget.me);
    expect(entry.waterRecovery, isFalse);
  });
}
