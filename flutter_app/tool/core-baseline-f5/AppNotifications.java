package com.dayu.zhishui;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;

import androidx.core.app.NotificationCompat;
import androidx.core.content.ContextCompat;
import androidx.core.graphics.drawable.IconCompat;

/**
 * 应用通知渠道与通知构建入口。
 *
 * F5：只改呈现层——渠道仍沿用原 ID 与重要性（避免重置用户已有设置），
 * 通知改用 NotificationCompat + Android 16 ProgressStyle 实时更新（Live Updates）：
 * 接水中显示设备名、原生计时器、待结算金额与「停止」动作；任务显示第 x/共 y 进度。
 * 低版本（API < 36）自动退回普通前台服务通知；未授予置顶权限时同样静默降级。
 */
public final class AppNotifications {
    public static final String CHANNEL_WATER_SESSION = "water_session";
    public static final String CHANNEL_WATER_RESULT = "water_result";
    public static final String CHANNEL_TASK_PROGRESS = "task_progress";

    public static final int WATER_SESSION_ID = 2201;
    public static final int WATER_RESULT_ID = 2202;
    public static final int TASK_PROGRESS_ID = 2301;
    public static final int TASK_RESULT_ID = 2302;

    private AppNotifications() {}

    public static void ensureChannels(Context context) {
        NotificationManager manager = context.getSystemService(NotificationManager.class);
        if (manager == null) return;

        NotificationChannel session = new NotificationChannel(
                CHANNEL_WATER_SESSION,
                "接水提醒",
                NotificationManager.IMPORTANCE_LOW
        );
        session.setDescription("显示设备启动及用水记录获取状态");
        session.setLockscreenVisibility(Notification.VISIBILITY_PRIVATE);
        session.setShowBadge(false);
        manager.createNotificationChannel(session);

        NotificationChannel result = new NotificationChannel(
                CHANNEL_WATER_RESULT,
                "接水完成",
                NotificationManager.IMPORTANCE_DEFAULT
        );
        result.setDescription("接水完成后显示本次消费与预计水量");
        result.setLockscreenVisibility(Notification.VISIBILITY_PRIVATE);
        manager.createNotificationChannel(result);

        NotificationChannel tasks = new NotificationChannel(
                CHANNEL_TASK_PROGRESS,
                "积分任务进度",
                NotificationManager.IMPORTANCE_LOW
        );
        tasks.setDescription("运行积分任务时显示当前任务与本次积分");
        tasks.setLockscreenVisibility(Notification.VISIBILITY_PRIVATE);
        tasks.setShowBadge(false);
        manager.createNotificationChannel(tasks);
    }

    public static boolean canPost(Context context, String channelId) {
        ensureChannels(context);
        NotificationManager manager = context.getSystemService(NotificationManager.class);
        if (manager == null || !manager.areNotificationsEnabled()) return false;
        NotificationChannel channel = manager.getNotificationChannel(channelId);
        return channel != null && channel.getImportance() != NotificationManager.IMPORTANCE_NONE;
    }

    /** 用户可在系统设置里关闭某个应用的实时更新；关闭后不请求置顶，只发普通通知。 */
    public static boolean canPromote(Context context) {
        if (!LiveUpdateSupport.INSTANCE.isSupported(Build.VERSION.SDK_INT)) return false;
        NotificationManager manager = context.getSystemService(NotificationManager.class);
        if (manager == null) return false;
        try {
            return manager.canPostPromotedNotifications();
        } catch (RuntimeException error) {
            return false;
        }
    }

    /**
     * 统一的基础 Builder：小图标、强调色、锁屏保护、静音、只响一次。
     */
    public static NotificationCompat.Builder builder(Context context, String channelId) {
        ensureChannels(context);
        return new NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.drawable.ic_water_drop)
                .setColor(ContextCompat.getColor(context, R.color.notification_accent))
                .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
                .setOnlyAlertOnce(true)
                .setSilent(true);
    }

    public static Notification waterProgress(
            Context context,
            WaterNotificationStage stage,
            String deviceName,
            boolean estimateVisible,
            long reservationId,
            long createdAt,
            long monitoringStartedAt,
            long timeoutMillis
    ) {
        WaterNotificationText content = WaterNotificationTextFormatter.INSTANCE.format(
                stage,
                deviceName,
                estimateVisible
        );
        boolean running = stage == WaterNotificationStage.RUNNING;
        NotificationCompat.Builder builder = builder(context, CHANNEL_WATER_SESSION)
                .setContentTitle(content.getTitle())
                .setContentText(content.getText())
                .setContentIntent(openApp(context, NativeRoutes.ROUTE_HOME, false, WATER_SESSION_ID))
                .setCategory(NotificationCompat.CATEGORY_PROGRESS)
                .setOngoing(true)
                .setTimeoutAfter(timeoutMillis)
                .setShowWhen(running && monitoringStartedAt > 0L)
                .setUsesChronometer(running && monitoringStartedAt > 0L)
                .setPublicVersion(publicVersion(
                        context,
                        CHANNEL_WATER_SESSION,
                        content.getPublicTitle(),
                        content.getPublicText(),
                        NativeRoutes.ROUTE_HOME,
                        WATER_SESSION_ID + 10
                ))
                .addAction(new NotificationCompat.Action(
                        R.drawable.ic_water_drop,
                        "停止",
                        stopWater(context, reservationId)
                ));

        if (running && monitoringStartedAt > 0L) {
            builder.setWhen(monitoringStartedAt)
                    .setSubText("已接水");
        } else {
            builder.setWhen(createdAt);
        }

        // 低版本继续显示不确定进度条；Android 16 起用 ProgressStyle 参与实时更新。
        builder.setProgress(0, 0, true);
        if (LiveUpdateSupport.INSTANCE.isSupported(Build.VERSION.SDK_INT)) {
            builder.setStyle(new NotificationCompat.ProgressStyle()
                    .setProgressIndeterminate(true)
                    .setProgressTrackerIcon(IconCompat.createWithResource(context, R.drawable.ic_water_drop)));
            if (canPromote(context)) {
                builder.setRequestPromotedOngoing(true);
                builder.setShortCriticalText(content.getShortCriticalText());
            }
        } else {
            builder.setStyle(new NotificationCompat.BigTextStyle().bigText(content.getText()));
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE);
        }
        return builder.build();
    }

    public static Notification waterResult(
            Context context,
            String title,
            String text,
            boolean recovery
    ) {
        return new NotificationCompat.Builder(context, CHANNEL_WATER_RESULT)
                .setSmallIcon(R.drawable.ic_water_drop)
                .setColor(ContextCompat.getColor(context, R.color.notification_accent))
                .setContentTitle(title)
                .setContentText(text)
                .setStyle(new NotificationCompat.BigTextStyle().bigText(text))
                .setContentIntent(openApp(context, NativeRoutes.ROUTE_HOME, recovery, WATER_RESULT_ID))
                .setPublicVersion(publicVersion(
                        context,
                        CHANNEL_WATER_RESULT,
                        "接水提醒",
                        "详情请打开应用查看",
                        NativeRoutes.ROUTE_HOME,
                        WATER_RESULT_ID + 10
                ))
                .setCategory(NotificationCompat.CATEGORY_STATUS)
                .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
                .setAutoCancel(true)
                .setOnlyAlertOnce(true)
                .setSilent(true)
                .build();
    }

    /** 锁屏公开版本：只有通用文案，不含设备名/账号/金额。 */
    public static Notification publicVersion(
            Context context,
            String channelId,
            String title,
            String text,
            String route,
            int requestCode
    ) {
        return new NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.drawable.ic_water_drop)
                .setColor(ContextCompat.getColor(context, R.color.notification_accent))
                .setContentTitle(title)
                .setContentText(text)
                .setContentIntent(openApp(context, route, false, requestCode))
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setOnlyAlertOnce(true)
                .setSilent(true)
                .build();
    }

    /**
     * 通知里的「停止」：下发设备停止请求（复用 DeviceApiImpl.stopDevice）。
     * 停止成功后服务会继续查询本次消费，与页面内停止的行为一致。
     */
    private static PendingIntent stopWater(Context context, long reservationId) {
        Intent intent = new Intent(context, WaterService.class)
                .setAction(WaterService.ACTION_STOP_DEVICE)
                .setData(Uri.parse("waterwidget:stop/" + reservationId))
                .putExtra(WaterService.EXTRA_RESERVATION_ID, reservationId);
        return PendingIntent.getService(
                context,
                2203,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );
    }

    /** 兼容既有调用（自动任务提醒）：默认进首页。 */
    public static PendingIntent openApp(Context context, boolean recovery, int requestCode) {
        return openApp(context, NativeRoutes.ROUTE_HOME, recovery, requestCode);
    }

    public static PendingIntent openApp(Context context, String route, boolean recovery, int requestCode) {
        Intent intent = new Intent(context, MainActivity.class)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK
                        | Intent.FLAG_ACTIVITY_SINGLE_TOP
                        | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        intent.putExtra(NativeRoutes.EXTRA_ROUTE, route);
        if (recovery) {
            intent.putExtra(NativeRoutes.EXTRA_OPEN_WATER_RECOVERY, true);
        }
        return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );
    }
}
