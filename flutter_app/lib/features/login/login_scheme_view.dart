// 登录方案入口：把当前步骤的输入区/操作区交给四个视觉方案之一。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/features/login/login_scheme.dart';
import 'package:dayu_zhishui/features/login/login_state.dart';
import 'package:dayu_zhishui/features/login/schemes/focus_login_scheme.dart';
import 'package:dayu_zhishui/features/login/schemes/flow_login_scheme.dart';
import 'package:dayu_zhishui/features/login/schemes/stack_login_scheme.dart';
import 'package:dayu_zhishui/features/login/schemes/timeline_login_scheme.dart';

/// 当前步骤的共享内容；由页面构建一次，四个方案只负责排版。
@immutable
class LoginSchemeData {
  const LoginSchemeData({
    required this.state,
    required this.fields,
    required this.actions,
    required this.error,
    required this.onStepSelected,
  });

  final LoginState state;
  final Widget fields;
  final Widget actions;
  final Widget? error;
  final ValueChanged<LoginStep> onStepSelected;
}

class LoginSchemeView extends StatelessWidget {
  const LoginSchemeView({super.key, required this.scheme, required this.data});

  final LoginScheme scheme;
  final LoginSchemeData data;

  @override
  Widget build(BuildContext context) {
    return switch (scheme) {
      LoginScheme.flow => FlowLoginScheme(data: data),
      LoginScheme.stack => StackLoginScheme(data: data),
      LoginScheme.timeline => TimelineLoginScheme(data: data),
      LoginScheme.focus => FocusLoginScheme(data: data),
    };
  }
}
