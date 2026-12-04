package com.dayu.zhishui

import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.os.Build
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeFalse
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * F5 验证：确认两条前台通知在 Android 16+ 真的被系统置顶为 Live Updates，
 * 并在系统/用户不允许置顶时（含 36.0 与更低版本）降级为普通 ongoing 通知。
 *
 * 只 post 展示层构建出的通知（不会启动服务/任务、不联网）。
 */
@RunWith(AndroidJUnit4::class)
class LiveUpdateNotificationTest {
    private val context: Context
        get() = ApplicationProvider.getApplicationContext()

    @Test
    fun waterLiveUpdateIsPromotedBySystem() {
        assumeTrue(Build.VERSION.SDK_INT >= 36)
        assumeTrue("系统/用户未允许置顶，另见降级用例", AppNotifications.canPromote(context))
        postAndAssertPromoted(9911, waterNotification())
    }

    @Test
    fun taskLiveUpdateIsPromotedBySystem() {
        assumeTrue(Build.VERSION.SDK_INT >= 36)
        assumeTrue("系统/用户未允许置顶，另见降级用例", AppNotifications.canPromote(context))
        postAndAssertPromoted(9912, taskNotification())
    }

    @Test
    fun notificationFallsBackWhenPromotionIsUnavailable() {
        assumeFalse("系统允许置顶，降级路径不适用", AppNotifications.canPromote(context))
        val manager = context.getSystemService(NotificationManager::class.java)
        manager.notify(9913, waterNotification())
        Thread.sleep(1_500L)

        val posted = manager.activeNotifications.firstOrNull { it.id == 9913 }?.notification
        assertNotNull("降级后通知仍需出现在通知栏", posted)
        assertTrue(
            "降级后应保留 ongoing 前台通知",
            posted!!.flags and Notification.FLAG_ONGOING_EVENT != 0
        )
        assertFalse(
            "未获得置顶许可时不应带 PROMOTED_ONGOING",
            posted.flags and Notification.FLAG_PROMOTED_ONGOING != 0
        )
    }

    private fun waterNotification(): Notification = AppNotifications.waterProgress(
        context,
        WaterNotificationStage.RUNNING,
        "测试饮水机",
        true,
        9911L,
        System.currentTimeMillis() - 125_000L,
        System.currentTimeMillis() - 125_000L,
        600_000L
    )

    private fun taskNotification(): Notification = TaskNotifications.build(
        context,
        TaskRunState(
            running = true,
            totalGained = 12,
            lanes = listOf(
                TaskLaneState(
                    laneId = 1,
                    laneCount = 1,
                    accountIndex = 2,
                    accountCount = 5,
                    accountLabel = "测试账号",
                    currentTask = "[APP] 每日浏览",
                    phase = TaskLanePhase.RUNNING_MISSION,
                    gained = 12
                )
            )
        )
    )

    private fun postAndAssertPromoted(id: Int, notification: Notification) {
        val manager = context.getSystemService(NotificationManager::class.java)
        assertTrue("通知不满足 Live Updates 条件", notification.hasPromotableCharacteristics())

        manager.notify(id, notification)
        Thread.sleep(1_500L)

        val posted = manager.activeNotifications.firstOrNull { it.id == id }?.notification
        assertNotNull("通知没有出现在通知栏", posted)
        assertTrue(
            "系统没有置顶该通知（FLAG_PROMOTED_ONGOING）",
            posted!!.flags and Notification.FLAG_PROMOTED_ONGOING != 0
        )
    }
}
