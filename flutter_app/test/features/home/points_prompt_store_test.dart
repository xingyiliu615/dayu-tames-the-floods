import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayu_zhishui/features/home/points_prompt_store.dart';

void main() {
  test('首次提示，dismiss 后 7 天内不再自动提示', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await PointsPromptStore.shouldPrompt('acct-1'), isTrue);

    await PointsPromptStore.dismiss('acct-1');
    expect(await PointsPromptStore.shouldPrompt('acct-1'), isFalse);
    expect(await PointsPromptStore.shouldPrompt('acct-2'), isTrue);
  });

  test('超过 7 天后重新提示', () async {
    final old = DateTime.now()
        .subtract(const Duration(days: 8))
        .millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'flutter.points.prompt.acct-1': old,
    });
    expect(await PointsPromptStore.shouldPrompt('acct-1'), isTrue);
  });

  test('空 accountId 不提示也不写键', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await PointsPromptStore.shouldPrompt(''), isFalse);
    await PointsPromptStore.dismiss('');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().isEmpty, isTrue);
  });
}
