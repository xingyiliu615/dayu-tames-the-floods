package com.dayu.zhishui.bridge

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import com.dayu.zhishui.AccountStore
import com.dayu.zhishui.DailySignInPlanner
import com.dayu.zhishui.DailySignInRule
import com.dayu.zhishui.IlifeApi
import com.dayu.zhishui.TokenValidity
import com.dayu.zhishui.bridge.pigeon.PointsActivationResult
import com.dayu.zhishui.bridge.pigeon.ScoreAccountOverview
import com.dayu.zhishui.bridge.pigeon.ScoreApi
import com.dayu.zhishui.bridge.pigeon.ScoreLogEntry
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.withContext
import java.util.Calendar

/**
 * 积分概览：逐账号复用核心 ScoreUiStateFactory + IlifeApi（与 ScoreActivity 同一链路）。
 *
 * 只把结果映射为 DTO：账号名改用别名或脱敏手机号，accountKey 改用不透明 accountId，
 * 日志内容（时间/标题/积分数）原样保留，不在 Dart 重复解析。
 */
class ScoreApiImpl(private val context: Context) : ScoreApi {

    override suspend fun openOfficialApp(): Boolean = withContext(Dispatchers.Main) {
        // 官方 Android 客户端的已知包名（应用商店页面/APK 信息）。未安装时退回商店搜索。
        val packages = listOf("com.cloudora.android", "com.hnkzy.smartLife")
        for (pkg in packages) {
            val launch = context.packageManager.getLaunchIntentForPackage(pkg) ?: continue
            launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            return@withContext try {
                context.startActivity(launch)
                true
            } catch (_: ActivityNotFoundException) {
                false
            } catch (_: SecurityException) {
                false
            }
        }
        val market = Intent(
            Intent.ACTION_VIEW,
            Uri.parse("market://search?q=" + Uri.encode("慧生活798"))
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(market)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: SecurityException) {
            false
        }
    }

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

    /**
     * 一键开启积分：用当前账号完成一次官方每日签到，再轮询 acc-score 确认档案出现。
     *
     * 官方积分页的“领取一次签到”就是这条链路；App 通道的 App 签名使用服务端时间桶
     * （IlifeApi 的 HTTP Date 偏移），与官方客户端一致。只在用户明确点击时调用。
     */
    override suspend fun activatePoints(): PointsActivationResult = withContext(Dispatchers.IO) {
        val account = AccountStore.getCurrent(context)
            ?: return@withContext PointsActivationResult(false, "请先登录")
        val useApp = !account.hasToken()
        val token = if (useApp) account.appToken else account.token
        if (token.isBlank()) return@withContext PointsActivationResult(false, "请先完成登录")
        val (mission, missionError) = awaitJson { IlifeApi.missionLstWithToken(token, useApp, it) }
        if (mission == null || mission.optInt("code", -1) != 0) {
            return@withContext PointsActivationResult(
                false,
                missionError ?: mission?.optString("msg")?.ifBlank { null } ?: "读取签到任务失败"
            )
        }
        val data = mission.optJSONObject("data")
        val daily = data?.optJSONObject("dailyRSP")
            ?: return@withContext PointsActivationResult(false, "官方没有返回签到任务，请去官方客户端完成")
        val adId = daily.optString("adId").trim()
        if (adId.isBlank()) {
            return@withContext PointsActivationResult(false, "官方没有返回签到任务，请去官方客户端完成")
        }
        val calendarDay = Calendar.getInstance().get(Calendar.DAY_OF_WEEK)
        val weekDay = if (calendarDay == Calendar.SUNDAY) 7 else calendarDay - 1
        val weekMask = data.optJSONObject("accScoreRsp")
            ?.optJSONObject("daily")?.optInt("week", 0) ?: 0
        val rules = buildList {
            val config = daily.optJSONArray("config") ?: return@buildList
            for (index in 0 until config.length()) {
                val rule = config.optJSONObject(index) ?: continue
                add(
                    DailySignInRule(
                        weekMask = rule.optInt("rule", 0),
                        score = rule.optInt("score", 0),
                        description = rule.optString("msg", "")
                    )
                )
            }
        }
        val plan = DailySignInPlanner.plan(
            weekMask = weekMask,
            weekDay = weekDay,
            adId = adId,
            score = daily.optInt("score", 5),
            rules = rules
        )
        if (plan.alreadySigned && weekMask != 0 && hasScoreProfile(token, useApp)) {
            return@withContext PointsActivationResult(true, "今日已签到，积分已可用")
        }
        val uid = account.uid?.takeIf { it.isNotBlank() }
            ?: return@withContext PointsActivationResult(false, "账号信息不完整，请重新登录后再试")
        if (plan.shouldSignIn) {
            val (json, error) = awaitJson {
                IlifeApi.scoreSendSignIn(
                    token,
                    uid,
                    plan.weekDay,
                    plan.adId,
                    plan.baseScore,
                    useApp,
                    it
                )
            }
            val code = json?.optInt("code", -999) ?: -999
            if (code != 0) {
                val message = error
                    ?: json?.optString("msg")?.ifBlank { null }
                    ?: "签到失败（code=$code）"
                return@withContext PointsActivationResult(false, message)
            }
        }
        // 签到后积分档案可能异步生成；最多轮询 5 秒。
        repeat(5) { attempt ->
            if (hasScoreProfile(token, useApp)) {
                return@withContext PointsActivationResult(
                    true,
                    if (plan.shouldSignIn) "签到成功，积分功能已开启" else "积分功能已可用"
                )
            }
            if (attempt < 4) delay(1_000)
        }
        PointsActivationResult(
            false,
            "签到已提交，但积分档案尚未出现；请下拉刷新，或去官方客户端确认"
        )
    }

    private suspend fun hasScoreProfile(token: String, useApp: Boolean): Boolean {
        val (json, _) = awaitJson { IlifeApi.accountScoreWithToken(token, useApp, it) }
        return json?.optInt("code", -1) == 0 && json.optJSONObject("data") != null
    }
}
