package com.dayu.zhishui.bridge

import android.content.Context
import com.dayu.zhishui.AccountStore
import com.dayu.zhishui.IlifeApi
import com.dayu.zhishui.TokenValidity
import com.dayu.zhishui.bridge.pigeon.ScoreAccountOverview
import com.dayu.zhishui.bridge.pigeon.ScoreApi
import com.dayu.zhishui.bridge.pigeon.ScoreLogEntry
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * 积分概览：逐账号复用核心 ScoreUiStateFactory + IlifeApi（与 ScoreActivity 同一链路）。
 *
 * 只把结果映射为 DTO：账号名改用别名或脱敏手机号，accountKey 改用不透明 accountId，
 * 日志内容（时间/标题/积分数）原样保留，不在 Dart 重复解析。
 */
class ScoreApiImpl(private val context: Context) : ScoreApi {

    override suspend fun loadScoreOverview(): List<ScoreAccountOverview> = withContext(Dispatchers.IO) {
        val currentPhone = AccountStore.getCurrent(context)?.phone
        // moved from ScoreActivity.kt:39-64（refreshScores 的账号筛选与请求顺序）
        AccountStore.list(context)
            .filter { it.hasToken() || it.hasAppToken() }
            .map { account ->
                val token = account.token?.takeIf { it.isNotBlank() } ?: account.appToken
                val useApp = !account.hasToken()
                val mission = awaitJson { IlifeApi.missionLstWithToken(token, useApp, it) }
                val score = awaitJson { IlifeApi.scoreLstWithToken(token, useApp, it) }
                // C2：可用积分以 acc-score 为准；mission 的 accScoreRsp 只用于任务进度。
                val accountScore = awaitJson { IlifeApi.accountScoreWithToken(token, useApp, it) }
                // moved from ScoreActivity.kt:52-56（登录失效优先于普通请求错误）
                val loginError = TokenValidity.expiredMessage(mission.json, useApp)
                    ?: TokenValidity.expiredMessage(score.json, useApp)
                    ?: TokenValidity.expiredMessage(accountScore.json, useApp)
                val state = ScoreUiStateFactory.from(
                    account,
                    mission.json,
                    score.json,
                    loginError ?: mission.err ?: score.err ?: accountScore.err
                )
                val scoreData = accountScore.json?.takeIf { it.optInt("code", -1) == 0 }
                    ?.optJSONObject("data")
                val hasScoreProfile = scoreData != null
                val display = if (hasScoreProfile) {
                    state.copy(
                        validScore = scoreData.optInt("validScore"),
                        totalScore = scoreData.optInt("totalScore", scoreData.optInt("validScore")),
                        validMoneyText = ScoreUiStateFactory.moneyText(scoreData.optInt("validScore")),
                        totalMoneyText = ScoreUiStateFactory.moneyText(
                            scoreData.optInt("totalScore", scoreData.optInt("validScore"))
                        ),
                        isReady = true,
                        message = if (state.logs.isEmpty()) {
                            "暂无积分变动"
                        } else {
                            "最近 ${state.logs.size} 条积分记录"
                        }
                    )
                } else {
                    val message = accountScore.json?.optString("msg")
                        ?.takeIf { it.contains("不存在积分") }
                        ?.let { "该账号未开通积分（官方客户端未启用）" }
                        ?: state.message.ifBlank { "该账号暂无积分信息" }
                    state.copy(isReady = false, message = message)
                }
                ScoreAccountOverview(
                    accountId = accountIdOf(account.phone.orEmpty()),
                    accountName = account.name?.takeIf { it.isNotBlank() }
                        ?: maskPhone(account.phone.orEmpty()).ifBlank { "未命名账号" },
                    validScore = display.validScore.toLong(),
                    totalScore = display.totalScore.toLong(),
                    validMoneyText = display.validMoneyText,
                    totalMoneyText = display.totalMoneyText,
                    ready = display.isReady,
                    message = display.message,
                    logs = display.logs.map {
                        ScoreLogEntry(
                            timeText = it.timeText,
                            scoreText = it.scoreText,
                            title = it.title,
                            isIncome = it.isIncome
                        )
                    },
                    isCurrent = account.phone == currentPhone,
                    hasAppToken = account.hasAppToken()
                )
            }
    }
}
