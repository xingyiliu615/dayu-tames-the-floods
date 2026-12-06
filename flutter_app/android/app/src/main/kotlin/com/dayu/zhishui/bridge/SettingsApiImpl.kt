package com.dayu.zhishui.bridge

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.PowerManager
import android.provider.Settings
import com.dayu.zhishui.AutoTasks
import com.dayu.zhishui.ThemeSettings
import com.dayu.zhishui.WaterEstimate
import com.dayu.zhishui.WaterUsageSettings
import com.dayu.zhishui.bridge.pigeon.AppearanceSettings
import com.dayu.zhishui.bridge.pigeon.AppThemeModeEnum
import com.dayu.zhishui.bridge.pigeon.AutoTaskSettingsData
import com.dayu.zhishui.bridge.pigeon.SettingsApi
import com.dayu.zhishui.bridge.pigeon.WaterUsageSettingsData
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.time.LocalTime

/** B-026/B-029/B-032：水量比例设置、外观设置、自动任务设置。 */
class SettingsApiImpl(
    private val context: Context,
    private val permissions: BridgePermissions
) : SettingsApi {

    override suspend fun readWaterUsageSettings(): WaterUsageSettingsData = withContext(Dispatchers.IO) {
        val estimate = WaterUsageSettings.read(context)
        WaterUsageSettingsData(
            visible = estimate.visible,
            amountYuan = estimate.amountYuan.toBigDecimal().stripTrailingZeros().toPlainString(),
            volumeMl = estimate.volumeMl.toBigDecimal().stripTrailingZeros().toPlainString()
        )
    }

    override suspend fun saveWaterUsageSettings(amountYuan: String, volumeMl: String, visible: Boolean) =
        withContext(Dispatchers.IO) {
            // moved from ui/WaterUsageSettings.kt:70-74（校验）+ L51-52（save）
            val amount = amountYuan.toDoubleOrNull()
            val volume = volumeMl.toDoubleOrNull()
            if (amount == null || !amount.isFinite() || amount <= 0) {
                throw BridgeError.invalid("请输入大于 0 的有效金额")
            }
            if (volume == null || !volume.isFinite() || volume <= 0) {
                throw BridgeError.invalid("请输入大于 0 的有效水量")
            }
            val ratioValid = (volume / amount).let { it.isFinite() && it > 0 }
            if (!ratioValid) throw BridgeError.invalid("换算比例过大或过小，请调整金额或水量。")
            WaterUsageSettings.save(context, WaterEstimate(visible, amount, volume))
        }

    override suspend fun readAppearanceSettings(): AppearanceSettings = withContext(Dispatchers.IO) {
        AppearanceSettings(
            mode = ThemeSettings.mode(context).toPigeon(),
            dynamicColor = ThemeSettings.dynamicColor(context),
            isDark = ThemeSettings.isDark(context)
        )
    }

    override suspend fun setThemeMode(mode: AppThemeModeEnum) = withContext(Dispatchers.IO) {
        ThemeSettings.setMode(context, mode.toCore())
    }

    override suspend fun setDynamicColor(enabled: Boolean) = withContext(Dispatchers.IO) {
        ThemeSettings.setDynamicColor(context, enabled)
    }

    override suspend fun readAutoTaskSettings(): AutoTaskSettingsData = withContext(Dispatchers.IO) {
        // moved from ui/AutoTaskSettings.kt:31-53（读状态）
        val time = AutoTasks.time(context)
        val power = context.getSystemService(PowerManager::class.java)
        AutoTaskSettingsData(
            enabled = AutoTasks.enabled(context),
            hour = time.hour.toLong(),
            minute = time.minute.toLong(),
            canScheduleExactAlarms = AutoTasks.permitted(context),
            ignoringBatteryOptimizations = power.isIgnoringBatteryOptimizations(context.packageName)
        )
    }

    override suspend fun setAutoTaskEnabled(enabled: Boolean) = withContext(Dispatchers.IO) {
        // moved from ui/AutoTaskSettings.kt:68-72（setEnabled + schedule + 通知权限）
        AutoTasks.setEnabled(context, enabled)
        if (enabled) {
            withContext(Dispatchers.Main) { permissions.requestNotificationsIfNeeded() }
        }
    }

    override suspend fun setAutoTaskTime(hour: Long, minute: Long) = withContext(Dispatchers.IO) {
        // moved from ui/AutoTaskSettings.kt:55-59（setTime + schedule）
        AutoTasks.setTime(context, LocalTime.of(hour.toInt(), minute.toInt()))
    }

    override suspend fun openExactAlarmSettings() = withContext(Dispatchers.Main) {
        // moved from ui/AutoTaskSettings.kt:79-82（精确闹钟授权页）
        val intent = Intent(
            Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
            Uri.parse("package:${context.packageName}")
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
    }

    override suspend fun openBatteryOptimizationSettings() = withContext(Dispatchers.Main) {
        // moved from ui/AutoTaskSettings.kt:84-89（忽略电池优化页）
        val intent = Intent(
            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
            Uri.parse("package:${context.packageName}")
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
    }

    override suspend fun requestNotificationPermission() = withContext(Dispatchers.Main) {
        // 用户要求在应用打开时请求；BridgePermissions 已处理已授权/请求中/Android 12 以下。
        permissions.requestNotificationsIfNeeded()
    }

    override suspend fun openNotificationSettings() = withContext(Dispatchers.Main) {
        // 动态岛/实时更新没有运行时权限，只能由用户在系统通知设置中开启/关闭。
        val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
            .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(intent)
        } catch (_: RuntimeException) {
            throw BridgeError.invalid("无法打开系统通知设置")
        }
    }
}
