// F4.5 验收页 · 转场与动效：FadeThrough（同级）、SharedAxis（二级页）。
// 时长取官方 Durations，不使用自写动画。
import 'package:animations/animations.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/features/debug/gallery/gallery_widgets.dart';
import 'package:water_widget/l10n/strings_gallery.dart';
import 'package:water_widget/theme/app_tokens.dart';

class MotionSection extends StatefulWidget {
  const MotionSection({super.key});

  @override
  State<MotionSection> createState() => _MotionSectionState();
}

class _MotionSectionState extends State<MotionSection> {
  bool _showFirst = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GallerySection(
      title: GalleryStrings.sectionMotion,
      source: GalleryStrings.sourceAnimations,
      children: [
        GalleryDemo(
          label: GalleryStrings.fadeThrough,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageTransitionSwitcher(
                duration: Durations.medium3,
                transitionBuilder: (child, primary, secondary) =>
                    FadeThroughTransition(
                      animation: primary,
                      secondaryAnimation: secondary,
                      child: child,
                    ),
                child: SizedBox(
                  key: ValueKey<bool>(_showFirst),
                  height: 96,
                  width: double.infinity,
                  child: Card.filled(
                    child: Center(
                      child: Text(
                        _showFirst
                            ? GalleryStrings.fadeThroughA
                            : GalleryStrings.fadeThroughB,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              M3EButton(
                onPressed: () => setState(() => _showFirst = !_showFirst),
                label: const Text(GalleryStrings.fadeThroughNext),
                style: M3EButtonStyle.outlined,
              ),
            ],
          ),
        ),
        GalleryDemo(
          label: GalleryStrings.sharedAxis,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: M3EButton(
              onPressed: () => _openSharedAxis(context),
              label: const Text(GalleryStrings.sharedAxisOpen),
              style: M3EButtonStyle.outlined,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openSharedAxis(BuildContext context) {
    return Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        transitionDuration: Durations.medium3,
        reverseTransitionDuration: Durations.medium3,
        pageBuilder: (context, animation, secondaryAnimation) =>
            const _SharedAxisDemoPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            SharedAxisTransition(
              animation: animation,
              secondaryAnimation: secondaryAnimation,
              transitionType: SharedAxisTransitionType.horizontal,
              child: child,
            ),
      ),
    );
  }
}

class _SharedAxisDemoPage extends StatelessWidget {
  const _SharedAxisDemoPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(GalleryStrings.sharedAxisPageTitle)),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          GalleryStrings.sharedAxisBody,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }
}
