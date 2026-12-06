import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayu_zhishui/features/me/update_prompt_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('默认允许自动提示', () async {
    expect(await UpdatePromptStore.shouldPrompt(), isTrue);
  });

  test('「稍后」后 24 小时内不再自动提示', () async {
    final now = DateTime(2026, 12, 6, 10);
    await UpdatePromptStore.suppressForDay(now: now);

    expect(
      await UpdatePromptStore.shouldPrompt(
        now: now.add(const Duration(hours: 23, minutes: 59)),
      ),
      isFalse,
    );
    expect(
      await UpdatePromptStore.shouldPrompt(
        now: now.add(const Duration(hours: 24)),
      ),
      isTrue,
    );
  });

  test('清除冷却后立即恢复提示', () async {
    await UpdatePromptStore.suppressForDay();
    await UpdatePromptStore.clear();
    expect(await UpdatePromptStore.shouldPrompt(), isTrue);
  });
}
