// 添加设备页文案（扫码/手输/权限/重复）。
abstract final class DeviceAddStrings {
  static const String title = '添加设备';
  static const String subtitle = '扫描二维码或填写设备编号';
  static const String fieldLabel = '设备编号 / 二维码内容';
  static const String fieldHelper = '扫码后会自动填入';
  static const String scan = '扫码添加';
  static const String scanOpening = '正在打开扫码…';
  static const String save = '保存设备';
  static const String cancel = '取消';
  static const String saving = '正在保存…';

  static const String scanned = '已识别设备编号';
  static String preview(String id) => '将添加：$id';
  static const String duplicatePreview = '该设备已在列表中，保存后会设为默认设备';
  static const String invalidTitle = '设备编号无效';
  static const String duplicateTitle = '设备已在列表中';
  static const String duplicateSaved = '该设备已在设备列表中，已设为控制中心默认设备';
  static const String saved = '设备已保存';
  static const String noLogin = '请先登录账户后再添加设备';
  static const String emptyInput = '请输入有效的设备编号';

  static const String permissionTitle = '需要相机权限';
  static const String permissionMessage =
      '相机权限被拒绝，无法扫码。你可以在系统设置中开启相机权限，或改为手动输入设备编号。';
  static const String permissionSettings = '去系统设置';
  static const String permissionRetry = '重新尝试扫码';
  static const String permissionManual = '改为手动输入';
  static const String scanFailedTitle = '扫码失败';
  static const String scanCancelled = '已取消扫码';

  static const String syncFailed = '设备列表同步失败，可能无法判断重复设备。';
  static const String syncing = '正在读取设备列表…';
  static const String offlineHint = '无法读取设备列表，仍可保存；重复设备会在保存时提示。';
}
