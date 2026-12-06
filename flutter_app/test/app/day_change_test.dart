import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayu_zhishui/app/day_change.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('首次使用只记录当天，不触发跨天刷新', () async {
    expect(
      await DayChangeStore.hasDayChanged(now: DateTime(2026, 12, 6, 8)),
      isFalse,
    );
  });

  test('同一天再次打开不刷新', () async {
    await DayChangeStore.hasDayChanged(now: DateTime(2026, 12, 6, 8));
    expect(
      await DayChangeStore.hasDayChanged(now: DateTime(2026, 12, 6, 23, 59)),
      isFalse,
    );
  });

  test('第二天打开触发一次刷新，之后当天不再触发', () async {
    await DayChangeStore.hasDayChanged(now: DateTime(2026, 12, 6, 23));
    expect(
      await DayChangeStore.hasDayChanged(now: DateTime(2026, 12, 7, 7)),
      isTrue,
    );
    expect(
      await DayChangeStore.hasDayChanged(now: DateTime(2026, 12, 7, 9)),
      isFalse,
    );
  });
}
