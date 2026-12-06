// 登录页视觉方案的唯一开关。
//
// 发布版默认 `flow`（与首页卡片层级最一致）；可在构建时用
// `--dart-define=LOGIN_SCHEME=stack|timeline|focus` 预览其他方案。
// 四个方案共用同一套步骤状态、文案与 MD3 组件，只改变排版。
enum LoginScheme { flow, stack, timeline, focus }

const String _loginSchemeName = String.fromEnvironment(
  'LOGIN_SCHEME',
  defaultValue: 'flow',
);

final LoginScheme kLoginScheme = switch (_loginSchemeName) {
  'stack' => LoginScheme.stack,
  'timeline' => LoginScheme.timeline,
  'focus' => LoginScheme.focus,
  _ => LoginScheme.flow,
};

String loginSchemeLabel(LoginScheme scheme) => switch (scheme) {
  LoginScheme.flow => 'A · 分步卡片',
  LoginScheme.stack => 'B · 三级卡片',
  LoginScheme.timeline => 'C · 步骤时间线',
  LoginScheme.focus => 'D · 沉浸聚焦',
};
