// 法律文本一致性：assets/legal/*.md 的文首版本必须与 kLegalVersion 一致，
// 且不得出现被禁止的表述（"完全免责""已获官方授权"等）或 token/手机号。
//
// 说明：flutter_test 的资源包会加载 flutter_app/ 下的文件，因此这里直接读取本地文件，
// 不依赖构建产物；同时验证 pubspec 已把 assets/legal/ 声明为资源。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:water_widget/features/legal/consent_store.dart';
import 'package:water_widget/features/legal/legal_text_loader.dart';

void main() {
  final files = <LegalDocument, File>{
    for (final document in LegalDocument.values)
      document: File(document.assetPath),
  };

  test('三份文档都存在且可解析出版本与正文', () {
    for (final entry in files.entries) {
      final file = entry.value;
      expect(file.existsSync(), isTrue, reason: '缺少 ${file.path}');
      final parsed = LegalTextLoader.parse(entry.key, file.readAsStringSync());
      expect(parsed.version, isNotEmpty);
      expect(parsed.updatedAt, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));
      expect(parsed.body.length, greaterThan(200));
    }
  });

  test('文档版本与 kLegalVersion 一致', () {
    for (final entry in files.entries) {
      final parsed = LegalTextLoader.parse(
        entry.key,
        entry.value.readAsStringSync(),
      );
      expect(
        parsed.version,
        kLegalVersion,
        reason: '${entry.value.path} 版本未同步',
      );
    }
  });

  test('pubspec 声明了 assets/legal/ 资源目录', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/legal/'));
  });

  test('不得出现"完全免责"或声称获得官方授权', () {
    const forbidden = ['完全免责', '不承担任何责任', '已获授权', '官方授权', '获得官方许可'];
    for (final entry in files.entries) {
      final text = entry.value.readAsStringSync();
      for (final word in forbidden) {
        expect(
          text.contains(word),
          isFalse,
          reason: '${entry.value.path} 出现禁用表述：$word',
        );
      }
    }
  });

  test('免责声明包含"法律规定不得免除的责任不受限制"', () {
    final text = files[LegalDocument.disclaimer]!.readAsStringSync();
    expect(text, contains('法律规定不得免除或限制的责任不受本条款限制'));
    expect(text, contains('积分冻结'));
    expect(text, contains('请求成功不等于积分到账'));
  });

  test('隐私说明只写已核实事实：不上传、清单内的地址与权限', () {
    final text = files[LegalDocument.privacy]!.readAsStringSync();
    expect(text, contains('本应用不向开发者或开发者选择的服务商'));
    expect(text, contains('GitHub'));
    expect(text, contains('相机'));
    expect(text, isNot(contains('示例域名')));
  });

  test('文档不含形似 token 的长串或完整手机号', () {
    final longSecret = RegExp(r'[A-Za-z0-9_\-]{32,}');
    final phone = RegExp(r'(?<!\d)1[3-9]\d{9}(?!\d)');
    for (final entry in files.entries) {
      final text = entry.value.readAsStringSync();
      // 允许 URL 路径（含 `/`）与 license 名称；只拦截无分隔的长串。
      expect(
        longSecret.allMatches(text).map((m) => m.group(0)).toList(),
        isEmpty,
        reason: '${entry.value.path} 出现疑似密钥长串',
      );
      expect(
        phone.hasMatch(text),
        isFalse,
        reason: '${entry.value.path} 出现完整手机号',
      );
    }
  });
}
