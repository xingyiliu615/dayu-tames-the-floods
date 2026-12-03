#!/usr/bin/env bash
# 一键生成 Pigeon 的 Dart 与 Kotlin 代码（幂等：重复运行不产生 diff 漂移）。
#
# 用法：bash flutter_app/tool/gen_pigeon.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PIGEON_IN="pigeons/bridge_api.dart"
DART_OUT="lib/data/generated/bridge_api.g.dart"
KOTLIN_OUT="android/app/src/main/kotlin/com/dayu/zhishui/bridge/pigeon/BridgeApi.g.kt"
KOTLIN_PACKAGE="com.dayu.zhishui.bridge.pigeon"

flutter pub get

dart run pigeon \
  --input "$PIGEON_IN" \
  --dart_out "$DART_OUT" \
  --kotlin_out "$KOTLIN_OUT" \
  --kotlin_package "$KOTLIN_PACKAGE"

echo "gen_pigeon: OK"
echo "  dart:   $DART_OUT"
echo "  kotlin: $KOTLIN_OUT"
