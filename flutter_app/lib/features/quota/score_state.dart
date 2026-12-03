// 额度详情·积分段视图状态。
import 'package:material_ui/material_ui.dart';

import 'package:dayu_zhishui/data/app_error.dart';
import 'package:dayu_zhishui/data/generated/bridge_api.g.dart';

enum ScoreStatus { loading, error, empty, data }

@immutable
class ScoreState {
  const ScoreState({
    this.status = ScoreStatus.loading,
    this.accounts = const <ScoreAccountOverview>[],
    this.error,
  });

  final ScoreStatus status;
  final List<ScoreAccountOverview> accounts;
  final AppError? error;

  int get readyAccounts => accounts.where((account) => account.ready).length;

  int get totalAvailableScore => accounts
      .where((account) => account.ready)
      .fold(0, (sum, account) => sum + account.validScore);

  bool get anyLoading => status == ScoreStatus.loading;

  ScoreState copyWith({
    ScoreStatus? status,
    List<ScoreAccountOverview>? accounts,
    AppError? error,
    bool clearError = false,
  }) {
    return ScoreState(
      status: status ?? this.status,
      accounts: accounts ?? this.accounts,
      error: clearError ? null : (error ?? this.error),
    );
  }
}
