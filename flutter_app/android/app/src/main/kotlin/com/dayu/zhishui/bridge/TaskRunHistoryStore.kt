// 任务运行记录的持久化存储（bridge 适配层）。
//
// 核心 `TaskRunRepository` 是进程级状态，杀进程后日志会消失；这里把 bridge 生成的
// 「日志 + 首次出现时间」保存到新的 SharedPreferences 文件，应用重启后仍可展示。
// 只保存已经脱敏的展示文本，不保存 token、手机号或请求参数。
package com.dayu.zhishui.bridge

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/** 一条待展示的运行记录；[time] 已包含日期前缀（MM-dd HH:mm:ss）。 */
data class TaskRunLogEntry(val line: String, val time: String)

/** 纯 JSON 编解码，便于 JVM 单测；损坏数据按空列表处理，不影响任务执行。 */
internal object TaskRunHistoryCodec {
    fun encode(entries: List<TaskRunLogEntry>): String {
        val array = JSONArray()
        for (entry in entries) {
            array.put(
                JSONObject()
                    .put("line", entry.line)
                    .put("time", entry.time)
            )
        }
        return array.toString()
    }

    fun decode(raw: String?): List<TaskRunLogEntry> {
        if (raw.isNullOrBlank()) return emptyList()
        return try {
            val array = JSONArray(raw)
            buildList {
                for (index in 0 until array.length()) {
                    val item = array.optJSONObject(index) ?: continue
                    val line = item.optString("line")
                    val time = item.optString("time")
                    if (line.isNotBlank() && time.isNotBlank()) {
                        add(TaskRunLogEntry(line, time))
                    }
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }
}

/**
 * 运行记录仓库：`current` 是最近一批（可能仍在运行），`history` 是之前批次。
 * 读取/写入都在 bridge 内，键名与旧应用无关，不影响任何既有存储。
 */
internal class TaskRunHistoryStore(context: Context) {
    private val preferences =
        context.applicationContext.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    fun loadCurrent(): List<TaskRunLogEntry> =
        TaskRunHistoryCodec.decode(preferences.getString(KEY_CURRENT, null))

    fun saveCurrent(entries: List<TaskRunLogEntry>) {
        preferences.edit().putString(KEY_CURRENT, TaskRunHistoryCodec.encode(entries)).apply()
    }

    fun loadHistory(): List<TaskRunLogEntry> =
        TaskRunHistoryCodec.decode(preferences.getString(KEY_HISTORY, null))

    fun saveHistory(entries: List<TaskRunLogEntry>) {
        preferences.edit()
            .putString(KEY_HISTORY, TaskRunHistoryCodec.encode(entries.takeLast(MAX_STORED_RECORDS)))
            .apply()
    }

    fun clear() {
        preferences.edit().remove(KEY_CURRENT).remove(KEY_HISTORY).apply()
    }

    companion object {
        const val PREFERENCES_NAME = "task_run_history"
        const val KEY_CURRENT = "current"
        const val KEY_HISTORY = "history"

        /** 存储上限：足够保留长期记录，又避免 SharedPreferences 无限增长。 */
        const val MAX_STORED_RECORDS = 5000

        /** 单次快照最多返回的记录数；界面按账号折叠展示。 */
        const val MAX_VISIBLE_RECORDS = 300
    }
}
