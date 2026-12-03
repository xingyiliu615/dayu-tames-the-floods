import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayu_zhishui/features/legal/consent_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 注意：getInstance 会返回同一个缓存实例，每个用例都必须重新
  // setMockInitialValues，否则会读到上一个用例的数据。
  //
  // 预置数据用去掉 flutter. 前缀的键（如 "legal.consent_version"）：setMockInitialValues
  // 会补上 flutter. 前缀、加载时再被去掉，于是 ConsentStore 的
  // "flutter.legal.consent_version" 读到的正是这里预置的值；若预置时带上 flutter.
  // 前缀会被补成双前缀，读不到。
  Future<SharedPreferences> fresh([
    Map<String, Object> initial = const <String, Object>{},
  ]) async {
    SharedPreferences.setMockInitialValues(initial);
    return SharedPreferences.getInstance();
  }

  group('ConsentStore 版本判定', () {
    test('没有记录时需要同意', () async {
      final prefs = await fresh();
      final consent = ConsentStore(prefs);
      expect(consent.read(), isNull);
      expect(consent.needsConsent(), isTrue);
    });

    test('记录当前版本后不再需要同意', () async {
      final consent = ConsentStore(await fresh());
      final agreedAt = DateTime(2026, 12, 3, 20, 30);
      final record = await consent.agree(agreedAt);
      expect(record.version, kLegalVersion);
      expect(record.agreedAt, agreedAt);
      expect(consent.needsConsent(), isFalse);
      expect(consent.read(), record);
    });

    test('版本落后于当前文本时需要重新展示', () async {
      final consent = ConsentStore(
        await fresh({
          "legal.consent_version": '2020-01-01-1',
          "legal.consent_at": 1000,
        }),
      );
      expect(consent.read()?.version, '2020-01-01-1');
      expect(consent.read()?.isCurrent, isFalse);
      expect(consent.needsConsent(), isTrue);
    });

    test('记录版本比当前新（降级安装）同样视为需要同意', () async {
      final consent = ConsentStore(
        await fresh({
          "legal.consent_version": '2099-01-01-1',
          "legal.consent_at": 1000,
        }),
      );
      expect(consent.needsConsent(), isTrue);
    });

    test('只有版本号没有时间时按 0 处理，不崩溃', () async {
      final consent = ConsentStore(
        await fresh({"legal.consent_version": kLegalVersion}),
      );
      final record = consent.read();
      expect(record, isNotNull);
      expect(record!.agreedAt.millisecondsSinceEpoch, 0);
      expect(consent.needsConsent(), isFalse);
    });

    test('空字符串版本视为没有记录', () async {
      final consent = ConsentStore(await fresh({"legal.consent_version": ''}));
      expect(consent.read(), isNull);
      expect(consent.needsConsent(), isTrue);
    });

    test('撤回同意删除两个键', () async {
      final consent = ConsentStore(await fresh());
      await consent.agree(DateTime(2026, 12, 3));
      await consent.clear();
      expect(consent.read(), isNull);
      expect(consent.needsConsent(), isTrue);
    });

    test('同意只写入独立 flutter.legal 键，不触碰其它设置', () async {
      final prefs = await fresh({'theme.mode': 'dark'});
      final consent = ConsentStore(prefs);
      await consent.agree(DateTime(2026, 12, 3));
      // 其它设置原样保留（键名前缀由 shared_preferences 自行处理，这里只看值）。
      expect(
        prefs.getString('theme.mode') ?? prefs.getString('flutter.theme.mode'),
        'dark',
      );
      // 写入后缓存里能看到完整的两个键（shared_preferences 写入时保留调用方的键名）。
      expect(
        prefs.getKeys(),
        containsAll(<String>[
          ConsentStore.versionKey,
          ConsentStore.agreedAtKey,
        ]),
      );
    });
  });
}
