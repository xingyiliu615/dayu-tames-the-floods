// 极简 Markdown 渲染：只支持本项目法律文本用到的少数语法。
//
// 支持：`#`/`##`/`###` 标题、`---` 分隔线、`-`/`1.` 列表、`>` 引用、
// `**粗体**`、`` `代码` `` 与 `[文字](http(s) 链接)`。
// 不引入第三方 Markdown 包：只为一个静态文档新增解析依赖不划算，且可控的排版更利于无障碍。
// 链接不使用手势：写成"文字（网址）"的纯文本，既保证可读、可被读屏逐字朗读，也不需要
// 管理 TapGestureRecognizer 的生命周期（法律文本里没有必须点击的超链接）。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/theme/app_tokens.dart';

class LegalMarkdown extends StatelessWidget {
  const LegalMarkdown({super.key, required this.data});

  final String data;

  @override
  Widget build(BuildContext context) {
    final blocks = parseLegalMarkdown(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final block in blocks) ...[
          _block(context, block),
          SizedBox(
            height: switch (block) {
              LegalHeading() => AppSpacing.sm,
              LegalDivider() => AppSpacing.md,
              _ => AppSpacing.xs,
            },
          ),
        ],
      ],
    );
  }

  Widget _block(BuildContext context, LegalBlock block) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    switch (block) {
      case LegalHeading(level: final level, text: final text):
        final style = switch (level) {
          1 => theme.textTheme.headlineSmall,
          2 => theme.textTheme.titleLarge,
          _ => theme.textTheme.titleMedium,
        };
        return Semantics(
          header: true,
          child: Text(
            text,
            style: style?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      case LegalDivider():
        return Divider(color: scheme.outlineVariant);
      case LegalQuote(text: final text):
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: AppSizes.focusRingWidth,
              height: theme.textTheme.bodyMedium!.fontSize! * 1.4,
              color: scheme.primary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _paragraph(context, text)),
          ],
        );
      case LegalListBlock():
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in block.items)
              Padding(
                padding: item.indent
                    ? const EdgeInsets.only(
                        left: AppSpacing.lg,
                        top: AppSpacing.xxs,
                      )
                    : const EdgeInsets.only(top: AppSpacing.xxs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.marker,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: _paragraph(context, item.text)),
                  ],
                ),
              ),
          ],
        );
      case LegalParagraph(text: final text):
        return _paragraph(context, text);
    }
  }

  Widget _paragraph(BuildContext context, String text) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Text.rich(
      TextSpan(children: _spans(text)),
      style: theme.textTheme.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
        height: 1.6,
      ),
    );
  }
}

// ============================ 解析 ============================

sealed class LegalBlock {
  const LegalBlock();
}

class LegalHeading extends LegalBlock {
  const LegalHeading(this.level, this.text);

  final int level;
  final String text;
}

class LegalDivider extends LegalBlock {
  const LegalDivider();
}

class LegalQuote extends LegalBlock {
  const LegalQuote(this.text);

  final String text;
}

class LegalListItem {
  const LegalListItem(this.marker, this.text, {this.indent = false});

  final String marker;
  final String text;

  /// 以两个空格开头的条目：无序列表下的缩进子项。
  final bool indent;
}

class LegalListBlock extends LegalBlock {
  const LegalListBlock(this.items);

  final List<LegalListItem> items;
}

class LegalParagraph extends LegalBlock {
  const LegalParagraph(this.text);

  final String text;
}

final RegExp _headingPattern = RegExp(r'^(#{1,3})\s+(.*)$');
final RegExp _orderedPattern = RegExp(r'^(\s*)(\d+)\.\s+(.*)$');
final RegExp _bulletPattern = RegExp(r'^(\s*)[-*+]\s+(.*)$');

/// 把法律文本的 Markdown 子集解析为块列表。
List<LegalBlock> parseLegalMarkdown(String source) {
  final blocks = <LegalBlock>[];
  final list = <LegalListItem>[];
  final paragraph = StringBuffer();

  void flushList() {
    if (list.isEmpty) return;
    blocks.add(LegalListBlock(List.of(list)));
    list.clear();
  }

  void flushParagraph() {
    final text = paragraph.toString().trim();
    paragraph.clear();
    if (text.isNotEmpty) blocks.add(LegalParagraph(text));
  }

  void flushAll() {
    flushParagraph();
    flushList();
  }

  for (final rawLine in source.split('\n')) {
    final line = rawLine.trimRight();
    final trimmed = line.trim();
    if (trimmed.isEmpty) {
      flushAll();
      continue;
    }
    if (trimmed == '---' || trimmed == '***') {
      flushAll();
      blocks.add(const LegalDivider());
      continue;
    }
    final heading = _headingPattern.firstMatch(line);
    if (heading != null) {
      flushAll();
      blocks.add(
        LegalHeading(heading.group(1)!.length, _plain(heading.group(2)!)),
      );
      continue;
    }
    if (trimmed.startsWith('> ')) {
      flushAll();
      blocks.add(LegalQuote(trimmed.substring(2).trim()));
      continue;
    }
    final ordered = _orderedPattern.firstMatch(line);
    if (ordered != null) {
      flushParagraph();
      list.add(
        LegalListItem(
          '${ordered.group(2)}.',
          ordered.group(3)!.trim(),
          indent: ordered.group(1)!.length >= 2,
        ),
      );
      continue;
    }
    final bullet = _bulletPattern.firstMatch(line);
    if (bullet != null) {
      flushParagraph();
      list.add(
        LegalListItem(
          '•',
          bullet.group(2)!.trim(),
          indent: bullet.group(1)!.length >= 2,
        ),
      );
      continue;
    }
    // 续行：接到上一段；列表中的续行接到最后一项。
    if (list.isNotEmpty) {
      final last = list.removeLast();
      list.add(
        LegalListItem(
          last.marker,
          '${last.text} $trimmed',
          indent: last.indent,
        ),
      );
      continue;
    }
    if (paragraph.isNotEmpty) paragraph.write(' ');
    paragraph.write(trimmed);
  }
  flushAll();
  return blocks;
}

/// 标题里不需要行内样式，直接去掉 Markdown 标记。
String _plain(String text) => text
    .replaceAll('**', '')
    .replaceAll(RegExp(r'`'), '')
    .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]*\)'), (m) => '${m.group(1)}');

final RegExp _inlinePattern = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`');
final RegExp _linkPattern = RegExp(r'\[([^\]]+)\]\((https?://[^)\s]+)\)');

/// 行内解析：粗体、代码、链接（转为"文字（网址）"纯文本）。
List<TextSpan> _spans(String text) {
  final normalized = text.replaceAllMapped(
    _linkPattern,
    (m) => '${m.group(1)}（${m.group(2)}）',
  );
  final spans = <TextSpan>[];
  var index = 0;
  for (final match in _inlinePattern.allMatches(normalized)) {
    if (match.start > index) {
      spans.add(TextSpan(text: normalized.substring(index, match.start)));
    }
    if (match.group(1) != null) {
      spans.add(
        TextSpan(
          text: match.group(1),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      );
    } else {
      spans.add(TextSpan(text: match.group(2)));
    }
    index = match.end;
  }
  if (index < normalized.length) {
    spans.add(TextSpan(text: normalized.substring(index)));
  }
  return spans;
}
