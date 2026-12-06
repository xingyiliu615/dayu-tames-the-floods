# 登录页重设计（P14）：三级步骤 × 4 个 MD3 方案

> 目标：把「手机号 + 图形验证码 + 短信验证码」拆成三级步骤，每级只有一个输入框，
> 输入框下方固定「确定 / 返回上一级」；组件全部来自 Material 3（`material_ui`）与项目
> `lib/widgets`，与首页使用同一套 `ColorScheme`、`CommonCard`、`AppTopBar` 与间距 token。
> 四个方案共用同一套状态、校验、焦点、倒计时与无障碍语义，只改变排版。
>
> 2026-12-06 用户选定 **A · 分步卡片**；A 的步骤图标容器使用 Material 3 Expressive
> 官方 `cookie9Sided` 不规则形（`M3EShapeContainer`），不再用圆形。

## 1. 交互骨架（所有方案一致）

1. **手机号**：11 位、1 开头；「确定」加载图形码成功后进入第 2 步。
2. **图形验证码**：图片 + 刷新按钮；「确定」发送短信成功后进入第 3 步。
3. **短信验证码**：显示脱敏手机号（如 `138****8000`）与重发倒计时；「确定并登录」成功后关闭页面。
4. 每一步都有「返回上一级」：第 2 步回手机号，第 3 步回图形码；第 1 步的返回即退出登录页。
5. 系统返回键/预测性返回：非第 1 步先回上一步，第 1 步才退出页面。
6. 手机号改变会清空旧图形码与短信状态；倒计时只阻止重发，不改变服务端规则。
7. 焦点：进入下一步后自动聚焦新输入框；刷新图形码后焦点回到图形码输入框。

## 2. 四个视觉方案

| 方案 | 名称 | 核心差异 | 适合 |
|---|---|---|---|
| A | 分步卡片 | 顶部三段进度 + 单张主卡；图标容器为官方 cookie9Sided 不规则形 | **已选定**：与首页卡片层级最一致，最稳 |
| B | 三级卡片 | 三级同屏，已完成步骤折叠成可回看的摘要 | 想让用户一眼看到三步关系 |
| C | 步骤时间线 | 左侧圆点与连接线，右侧展开当前步骤 | 强调顺序与进度感 |
| D | 沉浸聚焦 | 大号 `01 / 03`、弱化容器边界、底部操作 | 单手操作、年轻化 |

![四个登录方案的对比](screenshots/login-designs/compare.png)

分步细看：

- A：[第 1 步](screenshots/login-designs/flow-step1.png) · [第 2 步](screenshots/login-designs/flow-step2.png) · [第 3 步](screenshots/login-designs/flow-step3.png)
- B：[第 1 步](screenshots/login-designs/stack-step1.png)
- C：[第 1 步](screenshots/login-designs/timeline-step1.png)
- D：[第 1 步](screenshots/login-designs/focus-step1.png)

> 截图由 `flutter_app/tool/login_scheme_shots_test.dart` 在本机渲染（使用系统中文字体与
> Material Icons 字体，仅用于设计评审；不进入默认测试套件）。实机颜色会跟随动态取色，
> 与截图中的种子色不同。

## 3. 如何切换/确认

- 发布版默认使用 **A · 分步卡片**（`lib/features/login/login_scheme.dart` 的 `kLoginScheme`）。
- 构建时可预览其他方案：
  ```bash
  flutter run --dart-define=LOGIN_SCHEME=stack
  flutter run --dart-define=LOGIN_SCHEME=timeline
  flutter run --dart-define=LOGIN_SCHEME=focus
  ```
- debug 版登录页右上角有调色板按钮，可在应用内直接切换；release 版不显示该入口。
- 选定后把 `kLoginScheme` 的默认值改为对应方案即可；四个方案共用同一份业务代码，
  不存在分叉逻辑。

## 4. 无障碍与响应式

- 每个输入框都有 label、hint、错误文案；错误使用 `liveRegion` 语义。
- 「确定」按钮禁用/启用、步骤进度、已完成/待填写都有文字或语义标签，不只靠颜色。
- 触控目标：IconButton/按钮 ≥48dp；输入框高度沿用 M3 默认。
- 200% 字体：卡片与按钮纵向排列，不设固定高度；窄屏可滚动。
- 宽屏：内容最大宽度 `AppSpacing.formMaxWidth`（560dp）居中。
- 动效：步骤切换 200ms（`Durations.short4`），系统「移除动画」时为 0；无循环动画。

## 5. 本轮实现与未做

- 已实现：三级步骤状态、四个方案、debug 方案切换、欢迎页改为进入统一登录页。
- 未做（需要用户先选方案）：按所选方案微调品牌插画/文案/配色；未在真机动态取色下截图。
