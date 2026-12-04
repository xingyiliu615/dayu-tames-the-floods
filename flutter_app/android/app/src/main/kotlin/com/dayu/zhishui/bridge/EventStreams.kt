package com.dayu.zhishui.bridge

import android.content.Context
import com.dayu.zhishui.AccountStore
import com.dayu.zhishui.LoginStatusStore
import com.dayu.zhishui.TaskRunRepository
import com.dayu.zhishui.WaterControlState
import com.dayu.zhishui.bridge.pigeon.AccountLoginStatus
import com.dayu.zhishui.bridge.pigeon.DeviceControlState
import com.dayu.zhishui.bridge.pigeon.PigeonEventSink
import com.dayu.zhishui.bridge.pigeon.UpdateDownloadState
import com.dayu.zhishui.bridge.pigeon.UpdateCheckResult
import com.dayu.zhishui.bridge.pigeon.WatchDeviceStateStreamHandler
import com.dayu.zhishui.bridge.pigeon.WatchLoginStatusStreamHandler
import com.dayu.zhishui.bridge.pigeon.WatchTaskRunStreamHandler
import com.dayu.zhishui.bridge.pigeon.WatchUpdateDownloadStreamHandler
import com.dayu.zhishui.bridge.pigeon.WatchUpdateStatusStreamHandler
import io.flutter.plugin.common.BinaryMessenger
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.launch

/** 应用更新检查结果的进程内事件总线。 */
object UpdateStatusBus {
    // replay=1：自动检查发生在「我的」页创建之前时，后订阅的界面仍能看到最近一次结果。
    private val _events = MutableSharedFlow<UpdateCheckResult>(replay = 1, extraBufferCapacity = 1)
    val events = _events.asSharedFlow()
    fun emit(result: UpdateCheckResult) {
        _events.tryEmit(result)
    }
}

/** 应用内下载/校验进度的进程内事件总线。 */
object UpdateDownloadBus {
    private val _events = MutableSharedFlow<UpdateDownloadState>(replay = 1, extraBufferCapacity = 8)
    val events = _events.asSharedFlow()
    fun emit(state: UpdateDownloadState) {
        _events.tryEmit(state)
    }
}

/** 设备运行状态流（WaterControlState，不含 accountKey 等敏感信息）。 */
class DeviceStateStreamHandler : WatchDeviceStateStreamHandler() {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var job: Job? = null
    override fun onListen(p0: Any?, sink: PigeonEventSink<DeviceControlState>) {
        job = scope.launch {
            WaterControlState.state.collect { session ->
                sink.success(
                    DeviceControlState(
                        active = session != null,
                        deviceId = session?.deviceId ?: "",
                        starting = session?.starting ?: false,
                        accountId = session?.accountKey?.let(::accountIdOf) ?: ""
                    )
                )
            }
        }
    }
    override fun onCancel(p0: Any?) {
        job?.cancel()
        job = null
    }
}

/** 任务进度与结果流（日志/账号标签做手机号脱敏）。 */
class TaskRunStreamHandler(private val context: Context) : WatchTaskRunStreamHandler() {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var job: Job? = null
    override fun onListen(p0: Any?, sink: PigeonEventSink<com.dayu.zhishui.bridge.pigeon.TaskRunSnapshot>) {
        job = scope.launch {
            TaskRunRepository.state.collect { state -> sink.success(snapshotOf(context, state)) }
        }
    }
    override fun onCancel(p0: Any?) {
        job?.cancel()
        job = null
    }
}

/** 登录状态变化流（每次变化推送全部账户的状态快照，含 accountId）。 */
class LoginStatusStreamHandler(private val context: Context) : WatchLoginStatusStreamHandler() {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var job: Job? = null
    override fun onListen(p0: Any?, sink: PigeonEventSink<List<AccountLoginStatus>>) {
        job = scope.launch {
            LoginStatusStore.changes.collect {
                val statuses = AccountStore.list(context).map { account ->
                    AccountLoginStatus(
                        accountId = accountIdOf(account.phone.orEmpty()),
                        appStatus = LoginStatusStore.status(account, true).toPigeon(),
                        alipayStatus = LoginStatusStore.status(account, false).toPigeon()
                    )
                }
                sink.success(statuses)
            }
        }
    }
    override fun onCancel(p0: Any?) {
        job?.cancel()
        job = null
    }
}

/** 应用更新检查结果流。 */
class UpdateStatusStreamHandler : WatchUpdateStatusStreamHandler() {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var job: Job? = null
    override fun onListen(p0: Any?, sink: PigeonEventSink<UpdateCheckResult>) {
        job = scope.launch { UpdateStatusBus.events.collect { sink.success(it) } }
    }
    override fun onCancel(p0: Any?) {
        job?.cancel()
        job = null
    }
}

/** 应用内下载/校验进度流。 */
class UpdateDownloadStreamHandler : WatchUpdateDownloadStreamHandler() {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var job: Job? = null
    override fun onListen(p0: Any?, sink: PigeonEventSink<UpdateDownloadState>) {
        job = scope.launch { UpdateDownloadBus.events.collect { sink.success(it) } }
    }
    override fun onCancel(p0: Any?) {
        job?.cancel()
        job = null
    }
}

internal fun registerEventStreams(messenger: BinaryMessenger, context: Context) {
    WatchDeviceStateStreamHandler.register(messenger, DeviceStateStreamHandler())
    WatchTaskRunStreamHandler.register(messenger, TaskRunStreamHandler(context))
    WatchLoginStatusStreamHandler.register(messenger, LoginStatusStreamHandler(context))
    WatchUpdateStatusStreamHandler.register(messenger, UpdateStatusStreamHandler())
    WatchUpdateDownloadStreamHandler.register(messenger, UpdateDownloadStreamHandler())
}
