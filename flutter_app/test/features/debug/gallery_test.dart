import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/debug/gallery/m3_gallery_page.dart';
import 'package:water_widget/l10n/strings_gallery.dart';
import 'package:water_widget/theme/app_theme.dart';

void main() {
  testWidgets('组件画廊在浅色主题下渲染全部分组并标注来源', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 6000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const M3GalleryPage()),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);

    for (final title in <String>[
      GalleryStrings.sectionActions,
      GalleryStrings.sectionFeedback,
      GalleryStrings.sectionNavigation,
      GalleryStrings.sectionContainers,
      GalleryStrings.sectionMotion,
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }

    expect(find.text(GalleryStrings.sourceM3E), findsWidgets);
    expect(find.text(GalleryStrings.sourceAnimations), findsOneWidget);
    expect(find.text(GalleryStrings.wavyDeterminate), findsOneWidget);
    expect(find.text(GalleryStrings.navBar), findsOneWidget);
  });

  testWidgets('切换按钮点击后文案与选中态一起变化', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 6000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const M3GalleryPage()),
    );
    await tester.pump();

    expect(find.text(GalleryStrings.start), findsOneWidget);
    await tester.tap(find.text(GalleryStrings.start));
    await tester.pump();
    expect(find.text(GalleryStrings.stop), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
