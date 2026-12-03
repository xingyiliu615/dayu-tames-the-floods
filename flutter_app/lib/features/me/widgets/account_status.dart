// 登录状态文案 → StatusChip 色调。状态文字来自 Kotlin（TokenValidity.label），此处只做展示映射。
import 'package:water_widget/widgets/status_chip.dart';

StatusTone accountStatusTone(String status) {
  if (status.contains('失败')) return StatusTone.error;
  if (status.contains('需重新')) return StatusTone.warning;
  if (status.contains('有效')) return StatusTone.success;
  if (status.contains('随用水')) return StatusTone.primary;
  if (status.contains('检测中')) return StatusTone.primary;
  return StatusTone.neutral;
}
