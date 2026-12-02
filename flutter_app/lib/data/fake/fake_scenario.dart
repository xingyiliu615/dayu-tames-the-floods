/// Fake repository 的行为场景，用于契约测试与 debug 数据切换。
enum FakeScenario {
  /// 返回非空种子数据。
  data,

  /// 返回空集合 / 空态。
  empty,

  /// 模拟原生层抛 `PlatformException(code: 'NETWORK')`。
  error,

  /// 先延迟约 300ms，再按 data 场景返回。
  slow,
}
