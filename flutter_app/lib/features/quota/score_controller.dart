// 额度详情·积分段 view-model：多账号积分概览（数据与解析全部来自原生）。
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:water_widget/data/account_revision.dart';
import 'package:water_widget/data/providers.dart';
import 'package:water_widget/data/result.dart';
import 'package:water_widget/features/quota/score_state.dart';

final scoreControllerProvider =
    NotifierProvider.autoDispose<ScoreController, ScoreState>(
      ScoreController.new,
    );

class ScoreController extends Notifier<ScoreState> {
  Future<void>? _inFlight;
  bool _started = false;

  @override
  ScoreState build() {
    ref.listen<int>(accountRevisionProvider, (previous, next) {
      if (next != previous) unawaited(load());
    });
    return const ScoreState();
  }

  void ensureLoaded() {
    if (_started) return;
    _started = true;
    scheduleMicrotask(() => unawaited(load()));
  }

  Future<void> load() {
    final running = _inFlight;
    if (running != null) return running;
    final future = _load().whenComplete(() => _inFlight = null);
    _inFlight = future;
    return future;
  }

  Future<void> refresh() => load();

  Future<void> _load() async {
    if (state.accounts.isEmpty) {
      state = state.copyWith(status: ScoreStatus.loading, clearError: true);
    }
    final result = await ref.read(scoreRepositoryProvider).loadScoreOverview();
    if (!ref.mounted) return;
    switch (result) {
      case Ok(:final value):
        state = ScoreState(
          status: value.isEmpty ? ScoreStatus.empty : ScoreStatus.data,
          accounts: value,
        );
      case Err(:final error):
        if (state.accounts.isNotEmpty) {
          state = state.copyWith(error: error);
        } else {
          state = ScoreState(status: ScoreStatus.error, error: error);
        }
    }
  }
}
