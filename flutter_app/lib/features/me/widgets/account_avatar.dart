// 账号首字母头像：统一从标题（或脱敏手机号）取首字符，不含任何账号逻辑。
import 'package:material_ui/material_ui.dart';

import 'package:water_widget/theme/app_tokens.dart';

class AccountAvatar extends StatelessWidget {
  const AccountAvatar({super.key, required this.label, this.size = 48});

  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: scheme.primaryContainer,
          shape: const RoundedSuperellipseBorder(
            borderRadius: AppRadius.full,
          ),
        ),
        child: Text(
          initialOf(label),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }

  /// 标题为空时回退到「账」，与 UI 文案一致。
  static String initialOf(String label) {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return '账';
    return String.fromCharCode(trimmed.runes.first);
  }
}
