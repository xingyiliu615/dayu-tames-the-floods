import 'package:water_widget/data/fake/fake_data.dart';
import 'package:water_widget/data/fake/fake_scenario.dart';
import 'package:water_widget/data/generated/bridge_api.g.dart';
import 'package:water_widget/data/result.dart';

/// 统计 / 账单域 repository。
abstract class StatsRepository {
  Future<Result<String>> refreshRecentWaterBills();

  Future<Result<BillPage>> loadBills(String accountId, int page);

  Future<Result<BillRecord>> loadBillPayment(String accountId, String billId);
}

/// 通过 Pigeon 通道调用 Kotlin 原生核心。
class PigeonStatsRepository implements StatsRepository {
  PigeonStatsRepository({StatsApi? api}) : _api = api ?? StatsApi();

  final StatsApi _api;

  @override
  Future<Result<String>> refreshRecentWaterBills() =>
      guard(() => _api.refreshRecentWaterBills());

  @override
  Future<Result<BillPage>> loadBills(String accountId, int page) =>
      guard(() => _api.loadBills(accountId, page));

  @override
  Future<Result<BillRecord>> loadBillPayment(String accountId, String billId) =>
      guard(() => _api.loadBillPayment(accountId, billId));
}

/// 内存假数据实现，用于契约测试与 debug。
class FakeStatsRepository implements StatsRepository {
  FakeStatsRepository(
    this.scenario, {
    this.refreshResult,
    this.billPage,
    this.billRecord,
  });

  final FakeScenario scenario;
  final String? refreshResult;
  final BillPage? billPage;
  final BillRecord? billRecord;

  @override
  Future<Result<String>> refreshRecentWaterBills() => guard(
        () => resolveFake(
          scenario,
          data: () => refreshResult ?? fakeRefreshResult(),
          empty: () => refreshResult ?? fakeRefreshResult(),
        ),
      );

  @override
  Future<Result<BillPage>> loadBills(String accountId, int page) => guard(
        () => resolveFake(
          scenario,
          data: () => billPage ?? fakeBillPage(),
          empty: fakeBillPageEmpty,
        ),
      );

  @override
  Future<Result<BillRecord>> loadBillPayment(String accountId, String billId) =>
      guard(
        () => resolveFake(
          scenario,
          data: () => billRecord ?? fakeBillRecord(),
          empty: () => billRecord ?? fakeBillRecord(),
        ),
      );
}
