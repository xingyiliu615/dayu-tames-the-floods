package com.dayu.zhishui;

import android.app.Notification;
import android.app.NotificationManager;
import android.app.Service;
import android.appwidget.AppWidgetManager;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.SystemClock;
import android.widget.RemoteViews;
import android.widget.Toast;

import com.dayu.zhishui.ui.UsageHistoryStore;

import java.util.Collections;
import java.util.List;
import java.util.Set;
import java.util.concurrent.atomic.AtomicLong;

/**
 * 启动饮水设备并监测本次消费流水。
 *
 * 设备需要通过实体按钮完成实际出水；服务端生成新的成功消费流水后，
 * 发送本次消费与预计水量通知。
 */
public class WaterService extends Service {
    private static final String ACTION_QUERY_AFTER_STOP = "com.dayu.zhishui.QUERY_AFTER_STOP";
    public static final String ACTION_STOP_MONITORING = "com.dayu.zhishui.STOP_WATER_MONITORING";
    /** F5：通知「停止」动作，复用页面内停止设备的同一段逻辑。 */
    public static final String ACTION_STOP_DEVICE = "com.dayu.zhishui.STOP_WATER_DEVICE";
    public static final String EXTRA_RESERVATION_ID = "extra_reservation_id";
    public static final String EXTRA_DID = "extra_did";
    public static final String EXTRA_WIDGET_ID = "extra_widget_id";
    private static final String EXTRA_APP_TOKEN = "extra_app_token";
    private static final String EXTRA_SCORE_TOKEN = "extra_score_token";
    private static final String EXTRA_ACCOUNT_KEY = "extra_account_key";

    private static final long BASELINE_TIMEOUT_MILLIS = 4_000L;
    private static final long FIRST_POLL_DELAY_MILLIS = 4_000L;
    private static final long FAST_POLL_INTERVAL_MILLIS = 4_000L;
    private static final long SLOW_POLL_INTERVAL_MILLIS = 10_000L;
    private static final long FAST_POLL_WINDOW_MILLIS = 90_000L;
    private static final long FAST_POLL_AFTER_STOP_MILLIS = 2_000L;
    private static final long MAX_MONITOR_MILLIS = 10 * 60_000L;
    private static final AtomicLong NEXT_RESERVATION_ID = new AtomicLong();
    private static final AtomicLong ACTIVE_RESERVATION_ID = new AtomicLong();
    private static final AtomicLong STARTING_RESERVATION_ID = new AtomicLong();

    public static boolean isStarting() {
        return STARTING_RESERVATION_ID.get() != 0L;
    }

    private final Handler mainHandler = new Handler(Looper.getMainLooper());
    private Session session;
    private long ownedReservationId;
    /** 结算态通知由 20 秒定时器负责移除；onDestroy 先不要把它提前移除。 */
    private boolean keepSettledNotification;

    public enum StartResult {
        STARTED,
        ALREADY_RUNNING,
        FAILED
    }

    /**
     * 同一进程同一时间只允许一个接水监测会话，避免连续点击后把 A 设备的流水归给 B。
     */
    public static StartResult start(Context context, String did, int widgetId) {
        if (did == null || did.trim().isEmpty()) return StartResult.FAILED;
        Account account = AccountStore.getCurrent(context);
        if (account == null || !account.hasAppToken()) return StartResult.FAILED;
        long reservationId = NEXT_RESERVATION_ID.incrementAndGet();
        if (!ACTIVE_RESERVATION_ID.compareAndSet(0L, reservationId)) {
            return StartResult.ALREADY_RUNNING;
        }
        STARTING_RESERVATION_ID.set(reservationId);
        String accountKey = account.phone != null && !account.phone.isEmpty()
                ? account.phone
                : account.uid;
        WaterControlState.begin(reservationId, accountKey == null ? "" : accountKey, did);
        String scoreToken = account.hasToken() ? account.token : account.appToken;
        Intent intent = new Intent(context, WaterService.class)
                .putExtra(EXTRA_DID, did)
                .putExtra(EXTRA_WIDGET_ID, widgetId)
                .putExtra(EXTRA_APP_TOKEN, account.appToken)
                .putExtra(EXTRA_SCORE_TOKEN, scoreToken)
                .putExtra(EXTRA_ACCOUNT_KEY, accountKey == null ? "" : accountKey)
                .putExtra(EXTRA_RESERVATION_ID, reservationId);
        try {
            androidx.core.content.ContextCompat.startForegroundService(context, intent);
            return StartResult.STARTED;
        } catch (RuntimeException error) {
            releaseReservation(reservationId);
            return StartResult.FAILED;
        }
    }

    public static void queryAfterManualStop(Context context, long reservationId) {
        if (ACTIVE_RESERVATION_ID.get() != reservationId) return;
        context.startService(new Intent(context, WaterService.class)
                .setAction(ACTION_QUERY_AFTER_STOP)
                .putExtra(EXTRA_RESERVATION_ID, reservationId));
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent != null && ACTION_STOP_DEVICE.equals(intent.getAction())) {
            Session current = session;
            if (current != null && intent.getLongExtra(EXTRA_RESERVATION_ID, 0L) == current.reservationId) {
                stopDeviceFromNotification(current);
            } else if (current == null) {
                stopSelf(startId);
            }
            return START_NOT_STICKY;
        }
        if (intent != null && ACTION_QUERY_AFTER_STOP.equals(intent.getAction())) {
            Session current = session;
            if (current != null && intent.getLongExtra(EXTRA_RESERVATION_ID, 0L) == current.reservationId) {
                beginQueryAfterManualStop(current);
            } else if (current == null) {
                stopSelf(startId);
            }
            return START_NOT_STICKY;
        }
        if (intent != null && ACTION_STOP_MONITORING.equals(intent.getAction())) {
            Session current = session;
            if (current != null && intent.getLongExtra(EXTRA_RESERVATION_ID, 0L) == current.reservationId) {
                session = null;
                mainHandler.removeCallbacksAndMessages(null);
                releaseReservation(current.reservationId);
                stopForeground(STOP_FOREGROUND_REMOVE);
                stopSelf();
            } else if (current == null) {
                // 强制结束可能发生在 STARTING 阶段（服务还没创建 Session），
                // 此时必须按 Intent 里的 reservationId 释放，否则 ACTIVE 会一直占着。
                releaseReservation(intent.getLongExtra(EXTRA_RESERVATION_ID, ownedReservationId));
                stopForeground(STOP_FOREGROUND_REMOVE);
                stopSelf(startId);
            }
            return START_NOT_STICKY;
        }
        if (intent == null) {
            releaseReservation(ownedReservationId);
            stopSelf(startId);
            return START_NOT_STICKY;
        }
        long reservationId = intent.getLongExtra(EXTRA_RESERVATION_ID, 0L);
        if (
                reservationId <= 0L ||
                ACTIVE_RESERVATION_ID.get() != reservationId
        ) {
            stopSelf(startId);
            return START_NOT_STICKY;
        }
        ownedReservationId = reservationId;
        if (session != null) {
            return START_NOT_STICKY;
        }
        keepSettledNotification = false;

        final String did = intent.getStringExtra(EXTRA_DID);
        final int widgetId = intent.getIntExtra(
                EXTRA_WIDGET_ID,
                AppWidgetManager.INVALID_APPWIDGET_ID
        );
        final String appToken = intent.getStringExtra(EXTRA_APP_TOKEN);
        final String scoreToken = intent.getStringExtra(EXTRA_SCORE_TOKEN);
        final String accountKey = intent.getStringExtra(EXTRA_ACCOUNT_KEY);
        AppNotifications.ensureChannels(this);

        if (
                did == null ||
                did.trim().isEmpty() ||
                appToken == null ||
                appToken.isEmpty()
        ) {
            finishImmediate(
                    "设备启动失败",
                    "请检查设备控制登录信息与当前设备",
                    true,
                    startId
            );
            return START_NOT_STICKY;
        }

        Session started = new Session(
                startId,
                widgetId,
                reservationId,
                did,
                appToken,
                scoreToken,
                accountKey == null ? "" : accountKey,
                resolveDeviceName(accountKey == null ? "" : accountKey, did)
        );
        session = started;
        startAsForeground(WaterNotificationStage.STARTING);
        mainHandler.postDelayed(() -> expireIfNeeded(started), BASELINE_TIMEOUT_MILLIS + MAX_MONITOR_MILLIS);
        captureBaselines(started);
        return START_NOT_STICKY;
    }

    /**
     * 手动停止后的查询阶段：页面/通知都立即显示“结算中”，不再显示接水中。
     * 只清运行态，不释放本次会话；账单到达后由 finishConsumption 结束。
     */
    private void beginQueryAfterManualStop(Session current) {
        if (!isActive(current)) return;
        mainHandler.removeCallbacksAndMessages(null);
        WaterControlState.clear(current.reservationId);
        current.manualStopRequested = true;
        current.deviceStoppedNotified = true;
        current.fastPollsRemaining = 8;
        current.pollStartedElapsed = SystemClock.elapsedRealtime();
        scheduleExpiry(current);
        notifyWaterProgress(WaterNotificationStage.QUERYING);
        pollConsumption(current);
    }

    private void scheduleExpiry(Session current) {
        mainHandler.postDelayed(
                () -> expireIfNeeded(current),
                Math.max(1L, current.deadlineElapsed - SystemClock.elapsedRealtime())
        );
    }

    /**
     * 在真正启动设备前获取现有账单与积分流水 ID。即使旧订单稍后更新状态，
     * 也不会被误认为本次接水；网络较慢时最多等待四秒，不长期阻塞设备使用。
     */
    private void captureBaselines(Session current) {
        current.pendingBaselines = 0;
        if (!current.billToken.isEmpty()) current.pendingBaselines++;
        if (!current.scoreToken.isEmpty()) current.pendingBaselines++;

        if (current.pendingBaselines == 0) {
            beginDeviceStart(current);
            return;
        }

        mainHandler.postDelayed(
                () -> beginDeviceStart(current),
                BASELINE_TIMEOUT_MILLIS
        );

        if (!current.billToken.isEmpty()) {
            IlifeApi.billListWithToken(current.billToken, (json, err) ->
                    onMain(() -> {
                        if (!isActive(current) || current.baselineFrozen) return;
                        current.billBaselineReady = err == null && json != null && json.optInt("code", -1) == 0;
                        current.billBaseline = WaterBillParser.INSTANCE.recordKeys(json);
                        baselineFinished(current);
                    })
            );
        }
        if (!current.scoreToken.isEmpty()) {
            readScores(current, (json, err) ->
                    onMain(() -> {
                        if (!isActive(current) || current.baselineFrozen) return;
                        current.scoreBaselineReady = err == null && json != null && json.optInt("code", -1) == 0;
                        current.scoreBaseline = WaterConsumptionParser.INSTANCE.recordKeys(json);
                        baselineFinished(current);
                    })
            );
        }
    }

    private void baselineFinished(Session current) {
        current.pendingBaselines = Math.max(0, current.pendingBaselines - 1);
        if (current.pendingBaselines == 0) beginDeviceStart(current);
    }

    private void beginDeviceStart(Session current) {
        if (!isActive(current) || current.baselineFrozen || expireIfNeeded(current)) return;
        current.baselineFrozen = true;
        current.pollStartedElapsed = SystemClock.elapsedRealtime();
        // 用服务端时间（HTTP Date 偏移）而不是本机时钟：本机时间偏快/偏慢时，
        // 账单的 utime 会被 sinceMillis 过滤掉，导致物理停止后一直显示运行中。
        current.monitoringStartedAt = IlifeApi.serverNowMillis() / 1_000L * 1_000L;
        WaterApi.startWithToken(current.billToken, current.did, status ->
                onMain(() -> {
                    if (!isActive(current)) return;
                    STARTING_RESERVATION_ID.compareAndSet(current.reservationId, 0L);
                    updateWidget(current.widgetId, status);
                    if (!isSuccessStatus(status)) {
                        finishWithResult(
                                current,
                                "设备启动失败",
                                status == null ? "请返回应用检查设备与登录信息" : status,
                                true
                        );
                        return;
                    }

                    if (expireIfNeeded(current)) return;
                    WaterControlState.started(current.reservationId);
                    notifyWaterProgress(WaterNotificationStage.RUNNING);
                    mainHandler.postDelayed(
                            () -> pollConsumption(current),
                            FIRST_POLL_DELAY_MILLIS
                    );
                })
        );
    }

    private void pollConsumption(Session current) {
        if (!isActive(current)) return;
        if (expireIfNeeded(current)) return;
        final int generation = ++current.pollGeneration;
        if (!current.billToken.isEmpty()) {
            IlifeApi.billListWithToken(current.billToken, (billJson, billErr) ->
                    onMain(() -> {
                        if (!isActive(current) || generation != current.pollGeneration) return;
                        // 先看有没有“待结算”账单：设备通常已经停止，只是金额还没最终落库。
                        // 这样物理停止后 4~10 秒内页面/动态岛就能从“接水中”切到“结算中”。
                        long pendingSince = current.billBaselineReady ? 0L : current.monitoringStartedAt;
                        List<String> pending = WaterBillParser.INSTANCE.pendingIds(
                                billJson, current.billBaseline, current.did, pendingSince, 60_000L
                        );
                        if (!pending.isEmpty()) markDeviceStopped(current);
                        long since = current.billBaselineReady ? 0L : current.monitoringStartedAt;
                        List<String> billIds = WaterBillParser.INSTANCE.candidateIds(
                                billJson,
                                since,
                                current.billBaseline,
                                current.did,
                                Collections.singleton(3),
                                60_000L
                        );
                        pollBillDetails(current, generation, billIds, 0);
                    })
            );
        } else {
            pollScoreConsumption(current, generation);
        }
    }

    /** 物理停止的第一次确认：只切换展示与运行态，会话仍保留到账单到达。 */
    private void markDeviceStopped(Session current) {
        if (!isActive(current) || current.deviceStoppedNotified) return;
        current.deviceStoppedNotified = true;
        current.fastPollsRemaining = 8;
        current.pollStartedElapsed = SystemClock.elapsedRealtime();
        WaterControlState.clear(current.reservationId);
        notifyWaterProgress(WaterNotificationStage.QUERYING);
    }

    private void pollBillDetails(Session current, int generation, List<String> billIds, int index) {
        if (!isActive(current) || generation != current.pollGeneration || expireIfNeeded(current)) return;
        if (index >= billIds.size()) {
            pollScoreConsumption(current, generation);
            return;
        }
        String billId = billIds.get(index);
        IlifeApi.exchangeBillWithToken(current.billToken, billId, (detail, detailErr) -> onMain(() -> {
            if (!isActive(current) || generation != current.pollGeneration || expireIfNeeded(current)) return;
            WaterConsumption bill = WaterBillParser.INSTANCE.fromDetail(detail, billId, current.did);
            if (bill != null) {
                if (!current.accountKey.isEmpty()) UsageHistoryStore.INSTANCE.record(this, current.accountKey, bill);
                finishConsumption(current, bill);
            } else {
                pollBillDetails(current, generation, billIds, index + 1);
            }
        }));
    }

    private void readScores(Session current, IlifeApi.JsonCallback callback) {
        boolean useApp = current.scoreToken.equals(current.billToken);
        IlifeApi.scoreLstWithToken(current.scoreToken, useApp, (json, err) -> {
            if (json != null && json.optInt("code", 0) == -99 && !current.scoreToken.equals(current.billToken)) {
                IlifeApi.scoreLstWithToken(current.billToken, true, callback);
            } else {
                callback.onResult(json, err);
            }
        });
    }

    private void pollScoreConsumption(Session current, int generation) {
        if (!isActive(current) || generation != current.pollGeneration || expireIfNeeded(current)) return;
        readScores(current, (json, err) -> onMain(() -> {
            if (!isActive(current) || generation != current.pollGeneration || expireIfNeeded(current)) return;
            long since = current.scoreBaselineReady ? 0L : current.monitoringStartedAt;
            WaterConsumption consumption = WaterConsumptionParser.INSTANCE.latestSince(
                    json, since, current.did, current.scoreBaseline
            );
            if (consumption == null) {
                scheduleNextPoll(current);
                return;
            }
            if (!current.accountKey.isEmpty()) {
                UsageHistoryStore.INSTANCE.mergeAndRead(this, current.accountKey, json);
            }
            finishConsumption(current, consumption);
        }));
    }

    private boolean expireIfNeeded(Session current) {
        if (SystemClock.elapsedRealtime() < current.deadlineElapsed) return false;
        if (isActive(current)) {
            finishWithResult(current, "本次接水提醒已结束", "暂未获取到本次花费，请稍后查看消费记录", false);
        }
        return true;
    }

    private void scheduleNextPoll(Session current) {
        if (!isActive(current)) return;
        long delay;
        if (current.fastPollsRemaining > 0) {
            current.fastPollsRemaining--;
            delay = FAST_POLL_AFTER_STOP_MILLIS;
        } else if (SystemClock.elapsedRealtime() - current.pollStartedElapsed < FAST_POLL_WINDOW_MILLIS) {
            delay = FAST_POLL_INTERVAL_MILLIS;
        } else {
            delay = SLOW_POLL_INTERVAL_MILLIS;
        }
        mainHandler.postDelayed(() -> pollConsumption(current), delay);
    }

    /**
     * 结算完成：不立刻移除通知，而是把同一会话通知改成“金额已到达”的结束态，
     * 让动态岛有机会显示最终花费；20 秒后系统自动移除，若通知权限关闭则 Toast 兜底。
     */
    private void finishConsumption(Session current, WaterConsumption consumption) {
        if (!isActive(current)) return;
        session = null;
        mainHandler.removeCallbacksAndMessages(null);
        releaseReservation(current.reservationId);
        updateWidget(current.widgetId, "已停止");
        UsageHistoryStore.INSTANCE.notifyWaterSettled(current.accountKey);

        boolean posted = false;
        if (AppNotifications.canPost(this, AppNotifications.CHANNEL_WATER_SESSION)) {
            NotificationManager manager = getSystemService(NotificationManager.class);
            if (manager != null) {
                try {
                    manager.notify(
                            AppNotifications.WATER_SESSION_ID,
                            AppNotifications.waterSettled(
                                    this,
                                    consumption,
                                    WaterUsageSettings.INSTANCE.read(this),
                                    true
                            )
                    );
                    posted = true;
                    keepSettledNotification = true;
                } catch (RuntimeException ignored) {
                    // 厂商 ROM 可能拒绝更新正在前台的通知；下面回退到结果通知/Toast。
                }
            }
        }
        if (!posted) {
            stopForeground(STOP_FOREGROUND_REMOVE);
            showResult(
                    consumption.getCompletionTitle(),
                    consumption.completionText(WaterUsageSettings.INSTANCE.read(this)),
                    false
            );
            stopSelf();
            return;
        }
        // 结算态保持 20 秒的前台服务，让动态岛显示最终金额；随后主动移除。
        // 若 20 秒内用户启动了新设备（session 已重建），这里不能停掉新会话。
        final long settledReservationId = current.reservationId;
        mainHandler.postDelayed(() -> {
            if (ownedReservationId != settledReservationId) return;
            if (session != null || ACTIVE_RESERVATION_ID.get() != 0L) return;
            keepSettledNotification = false;
            stopForeground(STOP_FOREGROUND_REMOVE);
            stopSelf();
        }, 20_000L);
    }

    private void startAsForeground(WaterNotificationStage stage) {
        if (session == null) return;
        session.notificationStage = stage;
        Notification notification = buildProgressNotification(stage);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                    AppNotifications.WATER_SESSION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
            );
        } else {
            startForeground(AppNotifications.WATER_SESSION_ID, notification);
        }
    }

    private void notifyWaterProgress(WaterNotificationStage stage) {
        if (session == null) return;
        session.notificationStage = stage;
        NotificationManager manager = getSystemService(NotificationManager.class);
        if (manager == null) return;
        try {
            manager.notify(AppNotifications.WATER_SESSION_ID, buildProgressNotification(stage));
        } catch (SecurityException ignored) {
            // 用户关闭通知时，前台服务仍可继续；最终结果会回退为 Toast。
        }
    }

    private Notification buildProgressNotification(WaterNotificationStage stage) {
        return AppNotifications.waterProgress(
                this,
                stage,
                session.deviceName,
                WaterUsageSettings.INSTANCE.read(this).getVisible(),
                session.reservationId,
                session.createdAt,
                session.monitoringStartedAt,
                Math.max(1L, session.deadlineElapsed - SystemClock.elapsedRealtime())
        );
    }

    /**
     * F5：通知「停止」动作。停止请求复用页面内同一段逻辑，
     * 成功后由 queryAfterManualStop 接管（ACTION_QUERY_AFTER_STOP），失败则恢复原通知阶段。
     */
    private void stopDeviceFromNotification(Session current) {
        if (!isActive(current)) return;
        final WaterNotificationStage previous = current.notificationStage;
        current.stopSucceeded = false;
        notifyWaterProgress(WaterNotificationStage.STOPPING);
        // 停止请求可能因账号切换等原因被既有逻辑静默忽略。超时仍停留在 STOPPING：
        // 若停止本身成功（只是查询 Intent 没送到），直接进入结算；否则恢复原阶段。
        mainHandler.postDelayed(() -> {
            if (isActive(current) && current.notificationStage == WaterNotificationStage.STOPPING) {
                if (current.stopSucceeded) {
                    beginQueryAfterManualStop(current);
                } else {
                    notifyWaterProgress(previous);
                }
            }
        }, 10_000L);
        WaterNotificationActions.INSTANCE.stopDevice(this, current.did, message -> {
            if (message != null && !message.isEmpty()) {
                Toast.makeText(this, message, Toast.LENGTH_LONG).show();
                if (isActive(current)) notifyWaterProgress(previous);
            } else if (isActive(current)) {
                current.stopSucceeded = true;
            }
        });
    }

    /** 设备名只用于通知展示：优先匹配本次会话的账号，匹配不到再退回当前账号。 */
    private String resolveDeviceName(String accountKey, String did) {
        Account matched = null;
        for (Account account : AccountStore.list(this)) {
            String key = account.phone != null && !account.phone.isEmpty()
                    ? account.phone
                    : account.uid;
            if (key != null && key.equals(accountKey)) {
                matched = account;
                break;
            }
        }
        if (matched == null) matched = AccountStore.getCurrent(this);
        return matched == null ? "" : matched.deviceDisplayName(did);
    }

    private void finishWithResult(
            Session current,
            String title,
            String text,
            boolean recovery
    ) {
        if (!isActive(current)) return;
        session = null;
        mainHandler.removeCallbacksAndMessages(null);
        releaseReservation(current.reservationId);
        stopForeground(STOP_FOREGROUND_REMOVE);
        showResult(title, text, recovery);
        stopSelf();
    }

    private void finishImmediate(
            String title,
            String text,
            boolean recovery,
            int startId
    ) {
        session = null;
        mainHandler.removeCallbacksAndMessages(null);
        releaseReservation(ownedReservationId);
        stopForeground(STOP_FOREGROUND_REMOVE);
        showResult(title, text, recovery);
        stopSelf(startId);
    }

    private void showResult(String title, String text, boolean recovery) {
        boolean posted = false;
        if (AppNotifications.canPost(this, AppNotifications.CHANNEL_WATER_RESULT)) {
            NotificationManager manager = getSystemService(NotificationManager.class);
            if (manager != null) {
                try {
                    manager.notify(
                            AppNotifications.WATER_RESULT_ID,
                            AppNotifications.waterResult(this, title, text, recovery)
                    );
                    posted = true;
                } catch (SecurityException ignored) {
                    // Android 13+ 用户拒绝通知权限时使用 Toast 回退。
                }
            }
        }
        // 需要用户处理的失败同时弹 Toast，避免停留在主页时漏看通知。
        if (recovery || !posted) Toast.makeText(this, title + "：" + text, Toast.LENGTH_LONG).show();
    }

    private void updateWidget(int widgetId, String status) {
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) return;
        RemoteViews views = WaterWidgetProvider.buildViews(this, widgetId, status);
        AppWidgetManager.getInstance(this).updateAppWidget(widgetId, views);
    }

    private boolean isActive(Session expected) {
        return session == expected &&
                ACTIVE_RESERVATION_ID.get() == expected.reservationId;
    }

    private static void releaseReservation(long reservationId) {
        if (reservationId > 0L) {
            ACTIVE_RESERVATION_ID.compareAndSet(reservationId, 0L);
            STARTING_RESERVATION_ID.compareAndSet(reservationId, 0L);
            WaterControlState.clear(reservationId);
        }
    }

    private void onMain(Runnable action) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            action.run();
        } else {
            mainHandler.post(action);
        }
    }

    private static boolean isSuccessStatus(String status) {
        return status != null && status.contains("成功") && !status.contains("失败");
    }

    @Override
    public void onTimeout(int startId, int fgsType) {
        Session current = session;
        if (current != null) {
            finishWithResult(
                    current,
                    "本次接水提醒已结束",
                    "后台运行已结束，请稍后查看消费记录",
                    false
            );
        } else {
            releaseReservation(ownedReservationId);
            stopForeground(STOP_FOREGROUND_REMOVE);
            stopSelf(startId);
        }
    }

    @Override
    public void onDestroy() {
        session = null;
        mainHandler.removeCallbacksAndMessages(null);
        releaseReservation(ownedReservationId);
        if (!keepSettledNotification) {
            stopForeground(STOP_FOREGROUND_REMOVE);
        }
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    private static final class Session {
        final long createdAt = System.currentTimeMillis();
        final int startId;
        final int widgetId;
        final long reservationId;
        final String did;
        final String billToken;
        final String scoreToken;
        final String accountKey;
        final String deviceName;
        WaterNotificationStage notificationStage = WaterNotificationStage.STARTING;
        Set<String> billBaseline = Collections.emptySet();
        Set<String> scoreBaseline = Collections.emptySet();
        boolean billBaselineReady;
        boolean scoreBaselineReady;
        int pollGeneration;
        int fastPollsRemaining;
        boolean manualStopRequested;
        boolean deviceStoppedNotified;
        boolean stopSucceeded;
        int pendingBaselines;
        boolean baselineFrozen;
        long monitoringStartedAt;
        long pollStartedElapsed = SystemClock.elapsedRealtime();
        final long deadlineElapsed = SystemClock.elapsedRealtime() + BASELINE_TIMEOUT_MILLIS + MAX_MONITOR_MILLIS;

        Session(
                int startId,
                int widgetId,
                long reservationId,
                String did,
                String billToken,
                String scoreToken,
                String accountKey,
                String deviceName
        ) {
            this.startId = startId;
            this.widgetId = widgetId;
            this.reservationId = reservationId;
            this.did = did;
            this.billToken = billToken == null ? "" : billToken;
            this.scoreToken = scoreToken == null ? "" : scoreToken;
            this.accountKey = accountKey;
            this.deviceName = deviceName == null ? "" : deviceName;
        }
    }
}
