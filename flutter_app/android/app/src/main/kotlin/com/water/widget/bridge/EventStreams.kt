package com.water.widget.bridge

import android.content.Context
import com.water.widget.AccountStore
import com.water.widget.LoginStatusStore
import com.water.widget.TaskRunRepository
import com.water.widget.WaterControlState
import com.water.widget.bridge.pigeon.AccountLoginStatus
import com.water.widget.bridge.pigeon.DeviceControlState
import com.water.widget.bridge.pigeon.PigeonEventSink
import com.water.widget.bridge.pigeon.UpdateCheckResult
import com.water.widget.bridge.pigeon.WatchDeviceStateStreamHandler
import com.water.widget.bridge.pigeon.WatchLoginStatusStreamHandler
import com.water.widget.bridge.pigeon.WatchTaskRunStreamHandler
import com.water.widget.bridge.pigeon.WatchUpdateStatusStreamHandler
import io.flutter.plugin.common.BinaryMessenger
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.launch

/** 应用更新检查结果的进程内事件总线（更新无进程内下载，仅有检查结果）。 */
object UpdateStatusBus {
    // replay=1：自动检查发生在「我的」页创建之前时，后订阅的界面仍能看到最近一次结果。
    private val _events = MutableSharedFlow<UpdateCheckResult>(replay = 1, extraBufferCapacity = 1)
    val events = _events.asSharedFlow()
    fun emit(result: UpdateCheckResult) {
        _events.tryEmit(result)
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
                        starting = session?.starting ?: false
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
    override fun onListen(p0: Any?, sink: PigeonEventSink<com.water.widget.bridge.pigeon.TaskRunSnapshot>) {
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

internal fun registerEventStreams(messenger: BinaryMessenger, context: Context) {
    WatchDeviceStateStreamHandler.register(messenger, DeviceStateStreamHandler())
    WatchTaskRunStreamHandler.register(messenger, TaskRunStreamHandler(context))
    WatchLoginStatusStreamHandler.register(messenger, LoginStatusStreamHandler(context))
    WatchUpdateStatusStreamHandler.register(messenger, UpdateStatusStreamHandler())
}
