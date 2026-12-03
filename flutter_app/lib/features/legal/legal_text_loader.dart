// 法律文本加载器：读取 assets/legal/*.md 并解析文首的版本与更新日期。
//
// 文本只来自安装包内的资源（不联网）；解析失败时抛出 [LegalTextException]，
// 由页面展示可读的错误与重试，而不是静默显示半截文档。
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:water_widget/features/legal/consent_store.dart';

class LegalTextException implements Exception {
  const LegalTextException(this.message);

  final String message;

  @override
  String toString() => 'LegalTextException: $message';
}

/// 一份已解析的法律文档。`body` 是去掉"版本/日期"元信息后的 Markdown 正文。
class LegalDocumentText {
  const LegalDocumentText({
    required this.document,
    required this.version,
    required this.updatedAt,
    required this.body,
  });

  final LegalDocument document;
  final String version;

  /// 原样保留的更新日期字符串（如 `2026-12-03`）。
  final String updatedAt;

  /// 去掉元信息块后的正文（自第一个二级标题起）。
  final String body;
}

class LegalTextLoader {
  const LegalTextLoader({this.bundle});

  /// 资源来源；为空时使用 `rootBundle`（安装包内资源）。测试可注入内存资源。
  final AssetBundle? bundle;

  Future<LegalDocumentText> load(LegalDocument document) async {
    final source = bundle ?? rootBundle;
    String raw;
    try {
      raw = await source.loadString(document.assetPath);
    } catch (error) {
      throw LegalTextException('无法读取 ${document.assetPath}：$error');
    }
    return parse(document, raw);
  }

  /// 解析规则：`- 条款版本：<version>` 与 `- 更新日期：<date>`，正文自第一个 `## ` 开始。
  static LegalDocumentText parse(LegalDocument document, String raw) {
    final version = _field(raw, _versionPattern);
    final updatedAt = _field(raw, _updatedPattern);
    if (version == null || version.isEmpty) {
      throw LegalTextException('${document.assetPath} 缺少条款版本');
    }
    final start = raw.indexOf('\n## ');
    final body = start < 0 ? '' : raw.substring(start + 1).trim();
    if (body.isEmpty) {
      throw LegalTextException('${document.assetPath} 正文为空');
    }
    return LegalDocumentText(
      document: document,
      version: version,
      updatedAt: updatedAt ?? '',
      body: body,
    );
  }

  static final RegExp _versionPattern = RegExp(r'条款版本[：:]\s*(\S+)');
  static final RegExp _updatedPattern = RegExp(r'更新日期[：:]\s*(\S+)');

  static String? _field(String raw, RegExp pattern) =>
      pattern.firstMatch(raw)?.group(1)?.trim();
}

final legalTextLoaderProvider = Provider<LegalTextLoader>(
  (ref) => const LegalTextLoader(),
);

final legalDocumentProvider =
    FutureProvider.family<LegalDocumentText, LegalDocument>(
      (ref, document) => ref.watch(legalTextLoaderProvider).load(document),
    );
