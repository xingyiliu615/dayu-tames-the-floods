// F8：LicenseRegistry 中的上游、GPL 来源与原生依赖登记。
//
// Flutter 的 LicensePage 会自动汇总 pub 包（每个包自带 LICENSE）；这里补充
// 不会自动出现在 pub 包列表里的上游项目、FlClash 派生代码与 Android 原生依赖。
// 许可证全文以仓库根目录 LICENSE（GPL-3.0）与 LICENSE-MIT（上游 MIT）为准。
import 'package:flutter/foundation.dart';

bool _registered = false;

/// 幂等：main、关于页打开许可证页、测试都可安全调用多次。
void registerThirdPartyLicenses() {
  if (_registered) return;
  _registered = true;

  LicenseRegistry.addLicense(
    () => Stream<LicenseEntry>.fromIterable([
      const LicenseEntryWithLineBreaks(
        ['life-798 (upstream)'],
        _mitUpstream,
      ),
      const LicenseEntryWithLineBreaks(
        ['material_3_expressive'],
        _mitMaterial3,
      ),
      const LicenseEntryWithLineBreaks(
        ['FlClash'],
        _flClashNotice,
      ),
      const LicenseEntryWithLineBreaks(
        ['QuickieExtended'],
        _quickieNotice,
      ),
      const LicenseEntryWithLineBreaks(
        ['Alipay SDK'],
        _alipayNotice,
      ),
      const LicenseEntryWithLineBreaks(
        ['AndroidX', 'Kotlin', 'CameraX'],
        _apacheNotice,
      ),
      const LicenseEntryWithLineBreaks(
        ['ML Kit'],
        _mlKitNotice,
      ),
      const LicenseEntryWithLineBreaks(
        ['Flutter', 'Dart'],
        _flutterNotice,
      ),
      const LicenseEntryWithLineBreaks(
        ['大禹治水'],
        _projectNotice,
      ),
    ]),
  );
}

const String _mitUpstream = '''
MIT License

Copyright (c) 2026 nocookies111

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

Upstream: https://github.com/nocookies111/life-798
Based on commit: 86566185aac1138e80c49ff0267d42a18f3452ec (2026-10-22)
Full preserved text: LICENSE-MIT
''';

const String _mitMaterial3 = '''
MIT License

Copyright (c) 2026 Paa Developments <paa.code.me@gmail.com>

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

Vendored at: flutter_app/third_party/material_3_expressive
''';

const String _flClashNotice = '''
FlClash (https://github.com/concord-net/FlClash)
Copyright (c) FlClash contributors
Licensed under GNU General Public License v3.0.

This project adapted parts of FlClash/prism_ui: theme tokens, color scheme,
shape, cards, lists, chips, switches, skeletons, empty states, bottom sheets,
dialogs, metric cards and amount text. Each derived file keeps a source comment.
Full GPL-3.0 text: LICENSE.
''';

const String _quickieNotice = '''
QuickieExtended (https://github.com/T8RIN/QuickieExtended)
MIT License. Used for QR scanning through the Kotlin bridge.
Its transitive CameraX and ML Kit components keep their own licenses.
''';

const String _alipayNotice = '''
Alipay SDK for Android (com.alipay.sdk:alipaysdk-android)
Closed-source commercial SDK. Use is governed by the Alipay Open Platform
terms accepted by the distributor; this project does not relicense it.
''';

const String _apacheNotice = '''
AndroidX, Kotlin and CameraX are licensed under the Apache License 2.0.
You may obtain a copy at https://www.apache.org/licenses/LICENSE-2.0.
''';

const String _mlKitNotice = '''
ML Kit is provided by Google under the Google ML Kit terms:
https://developers.google.com/ml-kit/terms
It is used only through QuickieExtended for on-device QR scanning.
''';

const String _flutterNotice = '''
Flutter and Dart are licensed under the BSD-3-Clause license.
Copyright 2013 The Flutter Authors / the Dart project authors.
https://flutter.dev
''';

const String _projectNotice = '''
大禹治水 (com.dayu.zhishui) is distributed under GNU GPL-3.0.
Copyright in upstream portions remains with nocookies111 under MIT.
Full GPL text: LICENSE. Upstream MIT text: LICENSE-MIT.
Source and notices: NOTICE.md, THIRD_PARTY_NOTICES.md.
''';
