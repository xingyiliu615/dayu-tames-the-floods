package com.dayu.zhishui

import org.json.JSONObject
import java.util.Locale
import kotlin.math.abs
import kotlin.math.roundToInt

/**
 * 从积分流水/账单中识别一次饮水消费。
 *
 * P15：积分与支付宝金额分开保存，完成通知按用户规则展示：
 * 仅积分 → 积分数量；仅金额 → 金额；两者都有 → 两者都写。
 * 服务端当前没有返回可靠的出水毫升数字，水量仍按用户设置的比例估算。
 */
data class WaterConsumption(
    val spentScore: Int,
    val occurredAt: Long,
    val paymentYuan: Double? = null,
    val historyKey: String
) {
    /** 用于估算水量的总价值（1000 积分 = 1 元），不是展示金额。 */
    val scoreEquivalent: Int
        get() = spentScore + (((paymentYuan ?: 0.0) * 1000).roundToInt())

    /** 仅支付宝金额的展示（无金额时为 null）。 */
    val moneyOnlyText: String?
        get() {
            val yuan = paymentYuan ?: return null
            if (yuan <= 0.000001) return null
            return "¥${String.format(Locale.CHINA, "%.2f", yuan)}"
        }

    /** 仅积分的展示（无积分为 null）。 */
    val scoreOnlyText: String?
        get() = spentScore.takeIf { it > 0 }?.let { "$it 积分" }

    /** 按支付方式组合的金额/积分文本；零消费返回 ¥0.00。 */
    val moneyText: String
        get() = listOfNotNull(scoreOnlyText, moneyOnlyText)
            .joinToString(" + ")
            .ifEmpty { "¥0.00" }

    /** 按支付方式组合的消费文案；零消费返回「本次未产生费用」。 */
    val expenseText: String
        get() = if (scoreOnlyText == null && moneyOnlyText == null) {
            "本次未产生费用"
        } else {
            "本次消费 $moneyText"
        }

    val completionTitle: String
        get() = if (scoreEquivalent == 0) "设备使用已结束" else "接水完成"

    fun completionText(estimate: WaterEstimate = WaterEstimate()): String =
        if (scoreEquivalent == 0) {
            "本次未产生费用"
        } else if (estimate.visible) {
            "$expenseText · 水量约 ${estimate.waterText(scoreEquivalent)}"
        } else {
            expenseText
        }
}

object WaterBillParser {
    fun recordKeys(billJson: JSONObject?): Set<String> {
        if (billJson == null || billJson.optInt("code", -999) != 0) return emptySet()
        val records = WaterRecordFields.readRecords(billJson) ?: return emptySet()
        return buildSet {
            for (index in 0 until records.length()) {
                val record = records.optJSONObject(index) ?: continue
                if (record.optInt("type", Int.MIN_VALUE) == 91) {
                    add(WaterRecordFields.recordKey("bill", record, record.optJSONObject("data")))
                }
            }
        }
    }

    fun candidateIds(
        billJson: JSONObject?,
        sinceMillis: Long,
        excludedRecordKeys: Set<String>,
        expectedDeviceId: String,
        statuses: Set<Int> = setOf(3),
        sinceToleranceMillis: Long = 0L
    ): List<String> {
        if (billJson == null || billJson.optInt("code", -999) != 0) return emptyList()
        val records = WaterRecordFields.readRecords(billJson) ?: return emptyList()
        return (0 until records.length()).mapNotNull(records::optJSONObject)
            .filter { isWaterBill(it, statuses, expectedDeviceId) }
            .filter {
                val deviceId = WaterRecordFields.readDeviceId(it, it.optJSONObject("data"))
                expectedDeviceId.isBlank() || deviceId == null || deviceId == expectedDeviceId
            }
            .filter { WaterRecordFields.recordKey("bill", it, it.optJSONObject("data")) !in excludedRecordKeys }
            .filter {
                sinceMillis <= 0L ||
                    WaterRecordFields.normalizeEpochMillis(it.optLong("utime", it.optLong("ctime", 0L))) >=
                    (sinceMillis - sinceToleranceMillis).coerceAtLeast(0L)
            }
            .sortedByDescending {
                WaterRecordFields.normalizeEpochMillis(it.optLong("utime", it.optLong("ctime", 0L)))
            }
            .mapNotNull { it.optString("id").takeIf(String::isNotBlank) }
            .distinct()
    }

    /** 新的待结算账单（status=2）：设备已经停止，但金额尚未最终确定。 */
    fun pendingIds(
        billJson: JSONObject?,
        excludedRecordKeys: Set<String>,
        expectedDeviceId: String,
        sinceMillis: Long = 0L,
        sinceToleranceMillis: Long = 0L
    ): List<String> = candidateIds(
        billJson = billJson,
        sinceMillis = sinceMillis,
        excludedRecordKeys = excludedRecordKeys,
        expectedDeviceId = expectedDeviceId,
        statuses = setOf(2),
        sinceToleranceMillis = sinceToleranceMillis
    )

    fun fromDetail(response: JSONObject?, expectedBillId: String, expectedDeviceId: String): WaterConsumption? {
        if (response == null || response.optInt("code", -999) != 0) return null
        val bill = response.optJSONObject("data")?.optJSONObject("bill") ?: return null
        if (bill.optString("id") != expectedBillId) return null
        return latestSince(JSONObject().put("code", 0).put("data", org.json.JSONArray().put(bill)), 0L, expectedDeviceId)
    }

    /**
     * 设备账单的判定：type=91 + 指定状态；cata 缺失/6 直接接受。
     * 部分校区账单 cata 不是 6，但设备 ID 明确匹配本次会话时仍应完成结算，
     * 否则会把“设备已停止”永久留在接水中；设备 ID 不明确时仍要求 cata=6，避免串单。
     */
    private fun isWaterBill(record: JSONObject, statuses: Set<Int>, expectedDeviceId: String): Boolean {
        if (record.optInt("type", Int.MIN_VALUE) != 91) return false
        if (record.optInt("status", Int.MIN_VALUE) !in statuses) return false
        val cata = if (record.has("cata")) record.optInt("cata", -1) else null
        if (cata != null && cata != 6) {
            val deviceId = WaterRecordFields.readDeviceId(record, record.optJSONObject("data"))
            if (expectedDeviceId.isBlank() || deviceId != expectedDeviceId) return false
        }
        return true
    }

    fun latestSince(
        billJson: JSONObject?,
        sinceMillis: Long,
        expectedDeviceId: String = "",
        excludedRecordKeys: Set<String> = emptySet()
    ): WaterConsumption? {
        if (billJson == null || billJson.optInt("code", -999) != 0) return null
        val records = WaterRecordFields.readRecords(billJson) ?: return null
        var latest: WaterConsumption? = null
        for (index in 0 until records.length()) {
            val record = records.optJSONObject(index) ?: continue
            if (!isWaterBill(record, setOf(3), expectedDeviceId)) continue
            val recordKey = WaterRecordFields.recordKey(
                "bill",
                record,
                record.optJSONObject("data")
            )
            if (recordKey in excludedRecordKeys) continue
            val updatedAt = WaterRecordFields.normalizeEpochMillis(record.optLong("utime", 0L))
            val createdAt = WaterRecordFields.normalizeEpochMillis(record.optLong("ctime", 0L))
            val occurredAt = updatedAt.takeIf { it > 0L } ?: createdAt
            if (occurredAt < sinceMillis) continue
            // P15：积分抵扣（promo.type=4/discount）与支付宝实付（payment）分开保存；
            // 不再把 discount 加到 payment 里，否则完成通知无法告诉用户用了多少积分。
            val rawDiscount = if (record.optJSONObject("promo")?.optInt("type") == 4) {
                record.optDouble("discount", 0.0)
            } else {
                0.0
            }
            val scoreDiscount = rawDiscount.takeIf { it.isFinite() && it > 0.0 } ?: 0.0
            val hasPayment = record.has("payment") && !record.isNull("payment")
            // 既没有 payment 也没有积分抵扣：信息不足，保持旧行为不当作零元完成。
            if (!hasPayment && scoreDiscount == 0.0) continue
            val payment = if (hasPayment) record.optDouble("payment", Double.NaN) else 0.0
            if (!payment.isFinite() || payment < 0.0) continue
            val scoreCount = (scoreDiscount * 1000).roundToInt()

            val explicitDeviceId = WaterRecordFields.readDeviceId(record, record.optJSONObject("data"))
            if (expectedDeviceId.isNotBlank() &&
                explicitDeviceId != null &&
                explicitDeviceId != expectedDeviceId
            ) {
                continue
            }

            if (latest == null || occurredAt > latest.occurredAt) {
                latest = WaterConsumption(
                    spentScore = scoreCount,
                    occurredAt = occurredAt,
                    paymentYuan = payment,
                    historyKey = WaterRecordFields.recordKey("bill", record, record.optJSONObject("data"))
                )
            }
        }
        return latest
    }
}

object WaterConsumptionParser {
    private val amountKeys = arrayOf(
        "spend", "score", "changeScore", "change_score", "amount", "value", "num", "points"
    )

    fun recordKeys(scoreJson: JSONObject?): Set<String> {
        if (scoreJson == null || scoreJson.optInt("code", -999) != 0) return emptySet()
        val records = WaterRecordFields.readRecords(scoreJson) ?: return emptySet()
        return buildSet {
            for (index in 0 until records.length()) {
                val record = records.optJSONObject(index) ?: continue
                val data = record.optJSONObject("data")
                if (isConsumption(record, data)) {
                    add(WaterRecordFields.recordKey("score", record, data))
                }
            }
        }
    }

    fun latestSince(
        scoreJson: JSONObject?,
        sinceMillis: Long,
        expectedDeviceId: String = "",
        excludedRecordKeys: Set<String> = emptySet()
    ): WaterConsumption? {
        if (scoreJson == null || scoreJson.optInt("code", -999) != 0) return null
        val records = WaterRecordFields.readRecords(scoreJson) ?: return null
        var latest: WaterConsumption? = null
        for (index in 0 until records.length()) {
            val record = records.optJSONObject(index) ?: continue
            val data = record.optJSONObject("data")
            val occurredAt = WaterRecordFields.normalizeEpochMillis(record.optLong("ctime", 0L))
            if (occurredAt < sinceMillis) continue
            if (WaterRecordFields.recordKey("score", record, data) in excludedRecordKeys) continue

            val explicitDeviceId = WaterRecordFields.readDeviceId(record, data)
            if (expectedDeviceId.isNotBlank() &&
                explicitDeviceId != null &&
                explicitDeviceId != expectedDeviceId
            ) {
                continue
            }

            val amount = readSpentScore(record, data)
            if (amount <= 0 || !isConsumption(record, data)) continue
            if (latest == null || occurredAt > latest.occurredAt) {
                latest = WaterConsumption(
                    spentScore = amount,
                    occurredAt = occurredAt,
                    historyKey = data?.optString("sn")?.takeIf(String::isNotBlank)
                        ?.let { "bill:id:$it" } ?: WaterRecordFields.recordKey("score", record, data)
                )
            }
        }
        return latest
    }

    private fun readSpentScore(record: JSONObject, data: JSONObject?): Int {
        // 已验证的设备消费优先使用 spend；避免顶层 score=0 遮住 data.spend。
        readNonZero(data, "spend")?.let { return abs(it) }
        readNonZero(record, "spend")?.let { return abs(it) }

        val type = record.optInt("type", data?.optInt("type", Int.MIN_VALUE) ?: Int.MIN_VALUE)
        if (type != 107) return 0
        for (key in amountKeys) {
            if (key == "spend") continue
            readNonZero(record, key)?.let { return abs(it) }
        }
        if (data != null) {
            for (key in amountKeys) {
                if (key == "spend") continue
                readNonZero(data, key)?.let { return abs(it) }
            }
        }
        return 0
    }

    private fun isConsumption(record: JSONObject, data: JSONObject?): Boolean {
        val type = record.optInt("type", data?.optInt("type", Int.MIN_VALUE) ?: Int.MIN_VALUE)
        return type == 107
    }

    private fun readNonZero(json: JSONObject?, key: String): Int? {
        if (json == null || !json.has(key) || json.isNull(key)) return null
        return json.optInt(key, 0).takeIf { it != 0 }
    }
}

private object WaterRecordFields {
    private val deviceKeys = arrayOf("did", "deviceId", "device_id")
    private val recordIdKeys = arrayOf("id", "billId", "bill_id", "orderId", "order_id", "serialNo", "sn")

    fun readRecords(root: JSONObject): org.json.JSONArray? {
        root.optJSONArray("data")?.let { return it }
        val data = root.optJSONObject("data") ?: return null
        for (key in arrayOf("records", "items", "list", "content")) {
            data.optJSONArray(key)?.let { return it }
        }
        return null
    }

    fun recordKey(prefix: String, record: JSONObject, data: JSONObject?): String {
        for (key in recordIdKeys) {
            record.optString(key, "").trim().takeIf(String::isNotEmpty)?.let {
                return "$prefix:id:$it"
            }
        }
        if (data != null) {
            for (key in recordIdKeys) {
                data.optString(key, "").trim().takeIf(String::isNotEmpty)?.let {
                    return "$prefix:id:$it"
                }
            }
        }
        // 不包含 status/utime，确保旧的待确认订单变更状态后仍被视为同一条基线记录。
        return listOf(
            prefix,
            record.optLong("ctime", 0L).toString(),
            record.optInt("type", Int.MIN_VALUE).toString(),
            record.optString("owner", ""),
            record.optString("msg", ""),
            data?.optString("adId", "").orEmpty(),
            data?.optString("did", "").orEmpty()
        ).joinToString("|")
    }

    fun readDeviceId(record: JSONObject, data: JSONObject?): String? {
        record.optJSONObject("dev")?.optString("id")?.takeIf(String::isNotBlank)?.let { return it }
        for (key in deviceKeys) {
            record.optString(key, "").trim().takeIf(String::isNotEmpty)?.let { return it }
        }
        if (data != null) {
            for (key in deviceKeys) {
                data.optString(key, "").trim().takeIf(String::isNotEmpty)?.let { return it }
            }
        }
        return null
    }

    fun normalizeEpochMillis(value: Long): Long = when {
        value <= 0L -> 0L
        value < 10_000_000_000L -> value * 1000L
        else -> value
    }
}
