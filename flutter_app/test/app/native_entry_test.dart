import 'package:flutter_test/flutter_test.dart';

import 'package:water_widget/app/native_entry.dart';

void main() {
  test('解析已知路由', () {
    final home = NativeEntry.fromMap({'route': 'home', 'waterRecovery': false});
    final tasks = NativeEntry.fromMap({'route': 'tasks'});
    final me = NativeEntry.fromMap({'route': 'me'});

    expect(home?.target, NativeEntryTarget.home);
    expect(home?.waterRecovery, isFalse);
    expect(tasks?.target, NativeEntryTarget.tasks);
    expect(me?.target, NativeEntryTarget.me);
  });

  test('未知路由兜底首页', () {
    expect(
      NativeEntry.fromMap({'route': 'quota-detail'})?.target,
      NativeEntryTarget.home,
    );
    expect(
      NativeEntry.fromMap({'route': '/consumption'})?.target,
      NativeEntryTarget.home,
    );
  });

  test('缺少路由但带恢复标记时兜底首页并保留提示', () {
    final entry = NativeEntry.fromMap({'waterRecovery': true});
    expect(entry?.target, NativeEntryTarget.home);
    expect(entry?.waterRecovery, isTrue);
  });

  test('非 Map 载荷忽略', () {
    expect(NativeEntry.fromMap(null), isNull);
    expect(NativeEntry.fromMap('home'), isNull);
    expect(NativeEntry.fromMap(<Object?>[]), isNull);
  });

  test('waterRecovery 只接受 true', () {
    expect(
      NativeEntry.fromMap({'route': 'home', 'waterRecovery': 'true'})
          ?.waterRecovery,
      isFalse,
    );
  });
}
