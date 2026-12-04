// F8：打开 Flutter 官方 LicensePage；它汇总 pub 包，并显示 LicenseRegistry 中登记的上游/原生依赖。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/legal/third_party_licenses.dart';
import 'package:dayu_zhishui/l10n/strings.dart';

void openAppLicenses(BuildContext context, {String? version}) {
  registerThirdPartyLicenses();
  showLicensePage(
    context: context,
    applicationName: AppStrings.appName,
    applicationVersion: version,
    applicationLegalese: 'GPL-3.0 · 上游 life-798 (MIT) · 第三方组件',
  );
}
