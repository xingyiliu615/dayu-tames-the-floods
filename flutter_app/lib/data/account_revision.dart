// 账号变更信号：登录、切换、删除账号后自增。
//
// 账号本身由原生 AccountStore 持有（不透明 accountId），Dart 不缓存 token、不做账号逻辑；
// 这里只通知其它页面（首页）重新经 AccountApi 拉取数据，保证全应用使用同一当前账号。
import 'package:flutter_riverpod/flutter_riverpod.dart';

final accountRevisionProvider = NotifierProvider<AccountRevision, int>(
  AccountRevision.new,
);

class AccountRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}
