# third_party

本目录存放**原样复制**的第三方 Dart 源码，通过 `pubspec.yaml` 的 `path:` 依赖引入。
不改上游代码；需要修改行为时在上层包一层，或升级上游版本后重新复制。

| 目录 | 上游 | 原版本 | 许可证 | 复制日期 | 保留内容 |
|---|---|---|---|---|---|
| `material_3_expressive/` | https://pub.dev/packages/material_3_expressive | 1.2.3 | MIT（Copyright (c) 2026 Paa Developments） | 2026-12-03 | `lib/`、`pubspec.yaml`、`LICENSE`、`NOTICE`、`CHANGELOG.md`、`README.md` |

## 为什么落地到 third_party

- F4.5 要求组件与动效只能来自官方或**已下载到本地的组件库**，固定版本避免上游漂移；
- 社区包版本迭代快，`path` 依赖把实际评审过的字节固定在仓库里。

## 复制范围与裁剪

- 只复制运行时需要的 `lib/` 与许可/变更/说明文件；上游 `example/`、`test/`、
  `analysis_options.yaml` 未复制（不参与本工程构建，且 `example/` 体积大）。
- 未修改任何上游文件（含 `pubspec.yaml`，其 `version` 仍为 1.2.3）。
- `analysis_options.yaml` 已把 `third_party/**` 排除出本工程静态分析。

## 升级步骤

1. `flutter pub add material_3_expressive:<新版本>` 到临时工程，确认可解析；
2. 把 pub cache 中该版本的 `lib/`、`LICENSE`、`NOTICE`、`CHANGELOG.md`、`README.md`、
   `pubspec.yaml` 覆盖到本目录；
3. 更新本文件与 `docs/THIRD_PARTY_REUSE.md` 的版本号；
4. `flutter analyze` + `flutter build apk --debug` + `flutter test` 全过再提交。
