package com.water.widget.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.asPaddingValues
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.TextButton
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private const val INITIAL_LOG_COUNT = 8
private const val LOG_PAGE_SIZE = 12

@Composable
fun ScoreDashboardScreen(
    states: List<ScoreUiState>,
    refreshing: Boolean,
    onRefresh: () -> Unit,
    onLoadBill: (String, String) -> Unit,
    modifier: Modifier = Modifier,
    onBack: () -> Unit = {},
    onLoadMoreBills: (String) -> Unit = {}
) {
    var showingBills by rememberSaveable { mutableStateOf(false) }
    val readyStates = states.filter { it.isReady && !it.scoreLoading }
    val totalAvailableScore = readyStates.sumOf { it.validScore }
    val readyAccountCount = readyStates.size
    var headerHeightPx by remember { mutableIntStateOf(0) }
    val headerHeight = with(LocalDensity.current) { headerHeightPx.toDp() }
    val indicatorTopOffset = WindowInsets.statusBars.asPaddingValues().calculateTopPadding() + 16.dp + headerHeight

    Box(modifier = modifier.fillMaxSize().background(MaterialTheme.colorScheme.background)) {
        WaterPullRefresh(
            isRefreshing = refreshing,
            onRefresh = onRefresh,
            modifier = Modifier.fillMaxSize(),
            indicatorTopOffset = indicatorTopOffset
        ) { pullOffset ->
            LazyColumn(
                modifier = Modifier
                    .widthIn(max = WaterBreakpoints.contentMaxWidth)
                    .fillMaxSize()
                    .align(Alignment.TopCenter)
                    .statusBarsPadding()
                    .navigationBarsPadding()
                    .padding(horizontal = WaterSpacing.screenGutter),
                contentPadding = androidx.compose.foundation.layout.PaddingValues(vertical = 16.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp)
            ) {
                item {
                    Column(
                        modifier = Modifier.onSizeChanged { headerHeightPx = it.height },
                        verticalArrangement = Arrangement.spacedBy(4.dp)
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            IconButton(onClick = onBack) {
                                Icon(Icons.AutoMirrored.Rounded.ArrowBack, contentDescription = "返回",
                                    tint = MaterialTheme.colorScheme.onBackground)
                            }
                            Text(
                                "积分与消费记录",
                                modifier = Modifier.weight(1f),
                                style = MaterialTheme.typography.headlineSmall,
                                fontWeight = FontWeight.SemiBold,
                                color = MaterialTheme.colorScheme.onBackground
                            )
                        }
                        Text("积分收支与接水花费，分开查看更清楚",
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            style = MaterialTheme.typography.bodyMedium)
                        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                            FilterChip(selected = !showingBills, onClick = { showingBills = false }, label = { Text("积分明细") })
                            FilterChip(selected = showingBills, onClick = { showingBills = true }, label = { Text("接水消费") })
                        }
                    }
                }

                if (states.isNotEmpty() && !showingBills) {
                    item {
                        PullRefreshOffsetContent(pullOffset) {
                            ScoreSummaryCard(
                                accountCount = states.size,
                                readyAccountCount = readyAccountCount,
                                totalAvailableScore = totalAvailableScore,
                                loading = states.any { it.scoreLoading }
                            )
                        }
                    }
                }

                if (states.isEmpty()) {
                    item {
                        PullRefreshOffsetContent(pullOffset) {
                            Card(
                                shape = WaterShapeTokens.card,
                                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerLow),
                                elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
                            ) {
                                Column(
                                    Modifier.padding(WaterSpacing.lg),
                                    verticalArrangement = Arrangement.spacedBy(5.dp)
                                ) {
                                    Text("暂无可查询账号", style = MaterialTheme.typography.titleMedium,
                                        fontWeight = FontWeight.SemiBold)
                                    Text(
                                        "请先登录账号，完成后即可查看积分与接水记录。",
                                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                                        style = MaterialTheme.typography.bodySmall
                                    )
                                }
                            }
                        }
                    }
                } else {
                    items(states, key = { state -> state.accountKey }) { state ->
                        PullRefreshOffsetContent(pullOffset) {
                            if (showingBills) WaterBillAccountCard(state, onLoadBill, onLoadMoreBills) else ScoreAccountCard(state)
                        }
                    }
                }
                item { Spacer(Modifier.height(8.dp)) }
            }
        }
    }
}

@Composable
private fun ScoreSummaryCard(accountCount: Int, readyAccountCount: Int, totalAvailableScore: Int, loading: Boolean) {
    Card(
        shape = WaterShapeTokens.prominent,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.primaryContainer),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(Modifier.fillMaxWidth().padding(WaterSpacing.lg), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text("积分概览", style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold,
                color = MaterialTheme.colorScheme.onPrimaryContainer)
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.Bottom) {
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text("已获取可用积分合计", style = MaterialTheme.typography.labelMedium,
                        color = MaterialTheme.colorScheme.onPrimaryContainer.copy(alpha = 0.72f))
                    Text(
                        when {
                            readyAccountCount > 0 -> totalAvailableScore.toString()
                            loading -> "加载中…"
                            else -> "暂不可用"
                        },
                        style = if (readyAccountCount > 0) MaterialTheme.typography.displaySmall
                        else MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                        color = MaterialTheme.colorScheme.onPrimaryContainer
                    )
                }
                Text(
                    "${readyAccountCount}/${accountCount} 个账号已获取",
                    style = MaterialTheme.typography.labelMedium,
                    color = MaterialTheme.colorScheme.onPrimaryContainer.copy(alpha = 0.80f)
                )
            }
        }
    }
}

@Composable
private fun ScoreAccountCard(state: ScoreUiState) {
    var visibleLogCount by rememberSaveable(state.accountKey, state.logs.size) {
        mutableIntStateOf(INITIAL_LOG_COUNT)
    }
    val visibleLogs = state.logs.take(visibleLogCount)
    val hasMoreLogs = visibleLogCount < state.logs.size

    Card(
        shape = WaterShapeTokens.card,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerLow),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(Modifier.fillMaxWidth().padding(WaterSpacing.lg), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.Top) {
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                    Text(state.accountName, style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.SemiBold)
                    Text(
                        if (state.isReady || state.scoreLoading) state.message else "暂不可查询：${state.message}",
                        style = MaterialTheme.typography.bodySmall,
                        color = if (state.isReady || state.scoreLoading) MaterialTheme.colorScheme.onSurfaceVariant else MaterialTheme.colorScheme.error
                    )
                }
                Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    when {
                        state.scoreLoading -> Text("加载中…", style = MaterialTheme.typography.titleMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant)
                        !state.isReady -> Text("暂不可用", style = MaterialTheme.typography.titleMedium,
                            color = MaterialTheme.colorScheme.onSurfaceVariant)
                        else -> {
                            Text(state.validScore.toString(),
                                style = MaterialTheme.typography.headlineSmall,
                                fontWeight = FontWeight.Bold,
                                color = MaterialTheme.colorScheme.primary)
                            Text("可用 · ${state.validMoneyText}", style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                    }
                }
            }

            if (state.isReady && !state.scoreLoading) {
                HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.7f))
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Text("累计积分", color = MaterialTheme.colorScheme.onSurfaceVariant,
                        style = MaterialTheme.typography.bodySmall)
                    Text("${state.totalScore} · ${state.totalMoneyText}",
                        style = MaterialTheme.typography.bodySmall,
                        fontWeight = FontWeight.Medium)
                }
            }

            if (visibleLogs.isNotEmpty()) {
                Text("最近记录", style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.SemiBold,
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
                Column {
                    visibleLogs.forEachIndexed { index, log ->
                        if (index > 0) HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.5f))
                        Row(
                            Modifier.fillMaxWidth().padding(vertical = 10.dp),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                                Text(log.title, style = MaterialTheme.typography.bodyMedium,
                                    fontWeight = FontWeight.Medium)
                                Text(log.timeText, style = MaterialTheme.typography.labelSmall,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant)
                            }
                            Text(
                                log.scoreText,
                                style = MaterialTheme.typography.titleSmall,
                                fontWeight = FontWeight.Bold,
                                color = if (log.isIncome) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.tertiary
                            )
                        }
                    }
                }
            } else if (state.isReady) {
                Text(state.message, style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
            }

            if (hasMoreLogs) {
                FilledTonalButton(
                    onClick = { visibleLogCount = (visibleLogCount + LOG_PAGE_SIZE).coerceAtMost(state.logs.size) },
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text("查看更多记录（剩余 ${state.logs.size - visibleLogCount} 条）")
                }
            } else if (state.logs.size > INITIAL_LOG_COUNT) {
                Text("已展示 ${state.logs.size} 条最近记录",
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
        }
    }
}

@Composable
private fun WaterBillAccountCard(state: ScoreUiState, onLoadBill: (String, String) -> Unit, onLoadMoreBills: (String) -> Unit) {
    var visibleCount by rememberSaveable(state.accountKey) { mutableIntStateOf(INITIAL_LOG_COUNT) }
    Card(
        shape = WaterShapeTokens.card,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerLow),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(Modifier.fillMaxWidth().padding(WaterSpacing.lg), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text(state.accountName, style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold)
            Text(state.billMessage, style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant)
            state.bills.take(visibleCount).forEach { bill ->
                HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.5f))
                WaterBillRow(bill, onLoad = { onLoadBill(state.accountKey, bill.id) })
            }
            if (visibleCount < state.bills.size) {
                FilledTonalButton(
                    onClick = { visibleCount = (visibleCount + LOG_PAGE_SIZE).coerceAtMost(state.bills.size) },
                    modifier = Modifier.fillMaxWidth()
                ) { Text("查看更多接水记录") }
            } else if (state.hasMoreBills || state.billLoading) {
                FilledTonalButton(
                    onClick = { onLoadMoreBills(state.accountKey) },
                    enabled = !state.billLoading,
                    modifier = Modifier.fillMaxWidth()
                ) { Text(if (state.billLoading) "正在加载账单…" else "加载更多账单") }
            }
            if (state.bills.isNotEmpty()) {
                Text("接水记录包含积分与金额支付，不代表完整钱包收支。",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
        }
    }
}

@Composable
private fun WaterBillRow(bill: WaterBillLogUiState, onLoad: () -> Unit) {
    var expanded by rememberSaveable(bill.id) { mutableStateOf(false) }
    LaunchedEffect(bill.id, bill.payment, bill.loading, bill.error) {
        if (bill.payment == null && !bill.loading && bill.error == null) onLoad()
    }
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.Top) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Text(bill.title, style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.SemiBold)
                Text(bill.timeText, style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
            if (bill.payment != null) {
                Text(bill.payment.totalText, style = MaterialTheme.typography.titleMedium,
                    fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.primary)
            } else {
                Text(if (bill.error != null) "金额暂不可用" else "金额加载中…",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
        }
        TextButton(onClick = {
            expanded = !expanded
            if (expanded) onLoad()
        }) { Text(if (expanded) "收起支付明细" else "查看支付明细") }
        if (expanded) {
            when {
                bill.loading -> Text("正在加载支付明细…", style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
                bill.error != null -> {
                    Text(bill.error, style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.error)
                    TextButton(onClick = onLoad) { Text("重试") }
                }
                bill.payment != null -> {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                        Text("本次总花费", style = MaterialTheme.typography.bodySmall,
                            fontWeight = FontWeight.SemiBold)
                        Text(bill.payment.totalText, style = MaterialTheme.typography.bodySmall,
                            fontWeight = FontWeight.SemiBold)
                    }
                    if (bill.payment.parts.isEmpty()) {
                        Text("本笔账单未产生扣费", style = MaterialTheme.typography.bodySmall,
                            color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    bill.payment.parts.forEach { part ->
                        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                            Text(part.label, Modifier.weight(1f), style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant)
                            Text(part.value, style = MaterialTheme.typography.bodySmall)
                        }
                    }
                }
            }
        }
    }
}
