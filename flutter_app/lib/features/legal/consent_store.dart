// 使用须知同意记录：版本号 + 同意时间，只保存在本机 shared_preferences（独立 `flutter.legal.*` 键）。
//
// 判定规则（docs/PROGRESS.md F2）：
// - 没有记录 → 需要展示使用须知；
// - 记录的版本与当前法律文本版本不一致 → 需要重新展示；
// - 版本一致 → 已同意，直接进入应用。
import 'package:shared_preferences/shared_preferences.dart';

/// 当前法律文本版本。与 assets/legal/*.md 文首的「条款版本」一致；
/// 任一文档内容变更时必须同步提升（测试 `legal_texts_test.dart` 校验一致性）。
const String kLegalVersion = '2026-12-03-1';

/// 法律文档标识（对应 assets/legal/<文件名>.md）。
enum LegalDocument { disclaimer, privacy, licenses }

extension LegalDocumentPath on LegalDocument {
  String get assetPath => 'assets/legal/$name.md';
}

/// 同意记录的值对象。`agreedAt` 为同意时刻的本地时间。
class LegalConsent {
  const LegalConsent({required this.version, required this.agreedAt});

  final String version;
  final DateTime agreedAt;

  /// 记录是否对当前版本有效。
  bool get isCurrent => version == kLegalVersion;

  @override
  bool operator ==(Object other) =>
      other is LegalConsent &&
      other.version == version &&
      other.agreedAt == agreedAt;

  @override
  int get hashCode => Object.hash(version, agreedAt);
}

/// 同意记录的本地持久化。读写失败按「没有记录」处理（宁可多展示一次须知，也不跳过）。
///
/// 键名约定：代码里统一写完整的 `flutter.legal.*`（与主题设置的 `flutter.theme.*` 一致）。
/// shared_preferences 会再补一次自己的 `flutter.` 前缀——重复前缀只是多余，不影响读写语义；
/// 不做「去掉 flutter.」的改写，否则与既有 `flutter.theme.*` 的读法不一致，容易踩坑。
class ConsentStore {
  ConsentStore(this._prefs);

  final SharedPreferences _prefs;

  static const String versionKey = 'flutter.legal.consent_version';
  static const String agreedAtKey = 'flutter.legal.consent_at';

  /// shared_preferences 自行补的 `flutter.` 前缀（插件默认值）。
  static const String _pluginPrefix = 'flutter.';

  /// 读取记录时同时尝试「代码里的完整键」与「去掉 flutter. 的键」。
  ///
  /// 原因：shared_preferences 在写入时会自己补 `flutter.` 前缀，而读取时又去掉它。
  /// 因此 `setString('flutter.legal.x')` 之后，`getString('flutter.legal.x')` 在部分版本
  /// 上拿不到值（底层存的是 `flutter.flutter.legal.x`，读回来的键被去掉了两层中的一层）。
  /// 为了不依赖插件的具体行为，这里两种写法都试，取第一个非空值；写入只写一个键。
  String? _readString(String key) {
    final value = _prefs.getString(key);
    if (value != null) return value;
    if (key.startsWith(_pluginPrefix)) {
      return _prefs.getString(key.substring(_pluginPrefix.length));
    }
    return null;
  }

  int? _readInt(String key) {
    final value = _prefs.getInt(key);
    if (value != null) return value;
    if (key.startsWith(_pluginPrefix)) {
      return _prefs.getInt(key.substring(_pluginPrefix.length));
    }
    return null;
  }

  /// 读取已保存的记录；不存在或损坏时返回 null。
  ///
  /// 旧版本留下的键不删除：这样 UI 能区分「从未同意」与「同意过旧版本」。
  LegalConsent? read() {
    final version = _readString(versionKey);
    if (version == null || version.isEmpty) return null;
    final millis = _readInt(agreedAtKey) ?? 0;
    return LegalConsent(
      version: version,
      agreedAt: DateTime.fromMillisecondsSinceEpoch(millis),
    );
  }

  /// 是否需要对当前版本请求同意。
  bool needsConsent() {
    final record = read();
    return record == null || !record.isCurrent;
  }

  /// 记录同意：版本 + 时间（由调用方传入，便于测试）。返回写入后的记录。
  Future<LegalConsent> agree(DateTime now) async {
    final record = LegalConsent(version: kLegalVersion, agreedAt: now);
    await _prefs.setString(versionKey, record.version);
    await _prefs.setInt(agreedAtKey, record.agreedAt.millisecondsSinceEpoch);
    return record;
  }

  /// 撤回同意：删除两个键。
  ///
  /// 同时按「代码里的完整键」与「去掉 flutter. 的键」删除：读路径两种写法都会尝试
  /// （见 [_readString]），删除也必须覆盖两种，否则撤回后仍可能读到旧记录。
  Future<void> clear() async {
    for (final key in <String>[
      versionKey,
      agreedAtKey,
      versionKey.substring(_pluginPrefix.length),
      agreedAtKey.substring(_pluginPrefix.length),
    ]) {
      await _prefs.remove(key);
    }
  }
}
