package com.water.widget.ui

import androidx.compose.animation.BoundsTransform
import androidx.compose.animation.ExperimentalSharedTransitionApi
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.animateBounds
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Image
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.overscroll
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberOverscrollEffect
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.withoutVisualEffect
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowForwardIos
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.AccountBalanceWallet
import androidx.compose.material.icons.rounded.Check
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.DarkMode
import androidx.compose.material.icons.rounded.DeleteOutline
import androidx.compose.material.icons.rounded.Favorite
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.KeyboardArrowDown
import androidx.compose.material.icons.rounded.MoreVert
import androidx.compose.material.icons.rounded.Palette
import androidx.compose.material.icons.rounded.Person
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.NavigationRailItemDefaults
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.LookaheadScope
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalUriHandler
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.compose.ui.zIndex
import com.water.widget.AppThemeMode
import com.water.widget.BuildConfig
import com.water.widget.R
import com.water.widget.TaskRiskConsent
import kotlinx.coroutines.launch

private enum class DashboardTab(val label: String, val title: String) {
    CONTROL("控制", "饮水控制中心"),
    TASK("任务", "积分任务"),
    MINE("我的", "我的")
}

@OptIn(ExperimentalFoundationApi::class, ExperimentalMaterial3Api::class)
@Composable
fun DashboardScreen(
    state: DashboardUiState,
    onLogin: () -> Unit,
    onAccounts: () -> Unit,
    themeMode: AppThemeMode,
    onThemeModeChange: (AppThemeMode) -> Unit,
    dynamicColor: Boolean = false,
    onDynamicColorChange: (Boolean) -> Unit = {},
    onRunTasks: () -> Unit,
    onScores: () -> Unit,
    onWallet: () -> Unit,
    onSelectAccount: (String) -> Unit,
    onFetchDevices: () -> Unit,
    onRefreshHome: () -> Unit,
    onAddDevice: () -> Unit,
    onEditDevice: (String, String) -> Unit,
    onRemoveDevice: (String) -> Unit,
    onSelectDevice: (String) -> Unit,
    onStartDevice: (String) -> Unit,
    modifier: Modifier = Modifier,
    updateStatus: String = "当前版本 v${BuildConfig.VERSION_NAME}",
    autoUpdateLabel: String = "每天一次",
    onCheckUpdate: () -> Unit = {},
    onUpdateSettings: () -> Unit = {},
    onProject: () -> Unit = {},
    onStopDevice: (String) -> Unit = {},
    onOpenSupportLink: (String) -> Unit = LocalUriHandler.current::openUri,
    onPointsLogin: () -> Unit = {}
) {
    val colors = MaterialTheme.colorScheme
    val context = LocalContext.current
    var taskRiskConfirmed by remember { mutableStateOf(TaskRiskConsent.isConfirmed(context)) }
    var showTaskRiskDialog by rememberSaveable { mutableStateOf(false) }
    val pagerState = rememberPagerState(
        initialPage = DashboardTab.CONTROL.ordinal,
        pageCount = { DashboardTab.entries.size }
    )
    val coroutineScope = rememberCoroutineScope()
    val selectedTab = DashboardTab.entries[pagerState.currentPage]
    val controlScrollState = rememberScrollState()
    val taskScrollState = rememberScrollState()
    val mineScrollState = rememberScrollState()
    val mineOverscrollEffect = rememberOverscrollEffect()
    var showAccountSwitcher by rememberSaveable { mutableStateOf(false) }
    var showAppearanceSettings by rememberSaveable { mutableStateOf(false) }
    var showSupportDialog by rememberSaveable { mutableStateOf(false) }
    val openAccount: () -> Unit = {
        if (state.summary.hasAccount) showAccountSwitcher = true else onLogin()
    }
    val selectTab: (DashboardTab) -> Unit = { tab ->
        coroutineScope.launch { pagerState.animateScrollToPage(tab.ordinal) }
    }

    BoxWithConstraints(modifier = modifier.fillMaxSize().background(colors.background)) {
        val wideNavigation = maxWidth >= WaterBreakpoints.medium
        Scaffold(
            modifier = Modifier.fillMaxSize(),
            containerColor = colors.background,
            topBar = {
                DashboardTopBar(
                    tab = selectedTab,
                    hasAccount = state.summary.hasAccount,
                    onAccount = openAccount,
                    onRefresh = onRefreshHome,
                    refreshing = state.homeRefreshing
                )
            },
            bottomBar = {
                if (!wideNavigation) {
                    DashboardNavigationBar(selectedTab = selectedTab, onSelect = selectTab)
                }
            }
        ) { innerPadding ->
            Row(Modifier.fillMaxSize().padding(innerPadding)) {
                if (wideNavigation) {
                    DashboardNavigationRail(
                        selectedTab = selectedTab,
                        onSelect = selectTab,
                        hasAccount = state.summary.hasAccount,
                        onAccount = openAccount,
                        onAddDevice = onAddDevice
                    )
                }
                HorizontalPager(
                    state = pagerState,
                    modifier = Modifier.weight(1f).fillMaxHeight()
                ) { page ->
                    when (DashboardTab.entries[page]) {
                        DashboardTab.CONTROL -> {
                            WaterPullRefresh(
                                isRefreshing = state.homeRefreshing,
                                onRefresh = onRefreshHome,
                                modifier = Modifier.fillMaxSize()
                            ) { pullOffset ->
                                Column(
                                    modifier = Modifier
                                        .fillMaxSize()
                                        .verticalScroll(controlScrollState)
                                        .padding(horizontal = WaterSpacing.screenGutter, vertical = 16.dp),
                                    verticalArrangement = Arrangement.spacedBy(16.dp)
                                ) {
                                    Column(
                                        modifier = Modifier.offset(y = pullOffset),
                                        verticalArrangement = Arrangement.spacedBy(16.dp)
                                    ) {
                                        WaterResponsiveLayout { sizeClass ->
                                            HomeTab(
                                                state = state.summary,
                                                syncing = state.deviceSyncing,
                                                onLogin = onLogin,
                                                onSwitchAccount = { showAccountSwitcher = true },
                                                onFetchDevices = onFetchDevices,
                                                onAddDevice = onAddDevice,
                                                onEditDevice = onEditDevice,
                                                onRemoveDevice = onRemoveDevice,
                                                onSelectDevice = onSelectDevice,
                                                onStartDevice = onStartDevice,
                                                stoppingDeviceId = state.stoppingDeviceId,
                                                onStopDevice = onStopDevice,
                                                waterControl = state.waterControl,
                                                stopMessage = state.deviceStopMessage,
                                                wide = sizeClass != WaterWidthSizeClass.COMPACT
                                            )
                                        }
                                        Spacer(Modifier.height(8.dp))
                                    }
                                }
                            }
                        }

                        DashboardTab.TASK -> {
                            Column(
                                modifier = Modifier
                                    .fillMaxSize()
                                    .verticalScroll(taskScrollState)
                                    .padding(horizontal = WaterSpacing.screenGutter, vertical = 16.dp),
                                verticalArrangement = Arrangement.spacedBy(16.dp)
                            ) {
                                WaterResponsiveLayout(maxWidth = WaterBreakpoints.readingMaxWidth) {
                                    TaskScreen(state = state.tasks, onRun = {
                                        if (taskRiskConfirmed) onRunTasks() else showTaskRiskDialog = true
                                    })
                                }
                                Spacer(Modifier.height(8.dp))
                            }
                        }

                        DashboardTab.MINE -> {
                            Column(
                                modifier = Modifier
                                    .fillMaxSize()
                                    .verticalScroll(
                                        state = mineScrollState,
                                        overscrollEffect = mineOverscrollEffect?.withoutVisualEffect()
                                    )
                                    .padding(horizontal = WaterSpacing.screenGutter, vertical = 16.dp),
                                verticalArrangement = Arrangement.spacedBy(16.dp)
                            ) {
                                WaterResponsiveLayout {
                                    MineTab(
                                        state = state.summary,
                                        onLogin = onLogin,
                                        onPointsLogin = onPointsLogin,
                                        onAccounts = onAccounts,
                                        onSwitchAccount = { showAccountSwitcher = true },
                                        onScores = onScores,
                                        onWallet = onWallet,
                                        themeMode = themeMode,
                                        onOpenAppearanceSettings = { showAppearanceSettings = true },
                                        onOpenSupport = { showSupportDialog = true },
                                        updateStatus = updateStatus,
                                        autoUpdateLabel = autoUpdateLabel,
                                        onCheckUpdate = onCheckUpdate,
                                        onUpdateSettings = onUpdateSettings,
                                        onProject = onProject
                                    )
                                }
                                Spacer(Modifier.height(8.dp))
                            }
                        }
                    }
                }
            }
        }
    }

    if (showAccountSwitcher) {
        AccountSwitcherDialog(
            accounts = state.accounts,
            onDismiss = { showAccountSwitcher = false },
            onSelect = { phone ->
                showAccountSwitcher = false
                onSelectAccount(phone)
            }
        )
    }
    if (showAppearanceSettings) {
        AppearanceSettingsDialog(
            mode = themeMode,
            dynamicColor = dynamicColor,
            onDismiss = { showAppearanceSettings = false },
            onModeSelect = { mode ->
                showAppearanceSettings = false
                onThemeModeChange(mode)
            },
            onDynamicColorChange = onDynamicColorChange
        )
    }
    if (showSupportDialog) {
        SupportDeveloperDialog(onOpenLink = onOpenSupportLink, onDismiss = { showSupportDialog = false })
    }
    if (!taskRiskConfirmed && (pagerState.settledPage == DashboardTab.TASK.ordinal || showTaskRiskDialog)) {
        TaskRiskDialog(onConfirm = {
            TaskRiskConsent.confirm(context)
            taskRiskConfirmed = true
            showTaskRiskDialog = false
        })
    }
}

@Composable
private fun HomeTab(
    state: DashboardSummaryUiState,
    syncing: Boolean,
    onLogin: () -> Unit,
    onSwitchAccount: () -> Unit,
    onFetchDevices: () -> Unit,
    onAddDevice: () -> Unit,
    onEditDevice: (String, String) -> Unit,
    onRemoveDevice: (String) -> Unit,
    onSelectDevice: (String) -> Unit,
    onStartDevice: (String) -> Unit,
    stoppingDeviceId: String?,
    onStopDevice: (String) -> Unit,
    waterControl: com.water.widget.WaterControlSession? = null,
    stopMessage: String? = null,
    wide: Boolean = false
) {
    if (wide) {
        WaterTwoPane(
            primary = {
                HeroCard(state = state)
                if (state.hasAccount) PersonalUsageSummary(usage = state.usage)
            },
            secondary = {
                DeviceCard(
                    state = state,
                    syncing = syncing,
                    onFetchDevices = onFetchDevices,
                    onAddDevice = onAddDevice,
                    onEditDevice = onEditDevice,
                    onRemoveDevice = onRemoveDevice,
                    onSelectDevice = onSelectDevice,
                    onStartDevice = onStartDevice,
                    stoppingDeviceId = stoppingDeviceId,
                    onStopDevice = onStopDevice,
                    waterControl = waterControl,
                    stopMessage = stopMessage
                )
            }
        )
    } else {
        HeroCard(state = state)
        DeviceCard(
            state = state,
            syncing = syncing,
            onFetchDevices = onFetchDevices,
            onAddDevice = onAddDevice,
            onEditDevice = onEditDevice,
            onRemoveDevice = onRemoveDevice,
            onSelectDevice = onSelectDevice,
            onStartDevice = onStartDevice,
            stoppingDeviceId = stoppingDeviceId,
            onStopDevice = onStopDevice,
            waterControl = waterControl,
            stopMessage = stopMessage
        )
        if (state.hasAccount) PersonalUsageSummary(usage = state.usage)
    }
}

private val DashboardTab.icon: ImageVector
    get() = when (this) {
        DashboardTab.CONTROL -> Icons.Rounded.Home
        DashboardTab.TASK -> Icons.Rounded.CheckCircle
        DashboardTab.MINE -> Icons.Rounded.Person
    }

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun DashboardTopBar(
    tab: DashboardTab,
    hasAccount: Boolean,
    onAccount: () -> Unit,
    onRefresh: () -> Unit,
    refreshing: Boolean
) {
    val colors = MaterialTheme.colorScheme
    TopAppBar(
        title = { Text(tab.title, style = MaterialTheme.typography.titleLarge) },
        actions = {
            if (tab == DashboardTab.CONTROL) {
                IconButton(onClick = onRefresh, enabled = !refreshing) {
                    Icon(Icons.Rounded.Refresh, contentDescription = "刷新")
                }
            }
            if (tab == DashboardTab.MINE) {
                IconButton(onClick = onAccount) {
                    Icon(
                        Icons.Rounded.Person,
                        contentDescription = if (hasAccount) "切换账号" else "登录"
                    )
                }
            }
        },
        colors = TopAppBarDefaults.topAppBarColors(
            containerColor = colors.background,
            scrolledContainerColor = colors.surfaceContainer,
            titleContentColor = colors.onSurface,
            actionIconContentColor = colors.onSurfaceVariant
        )
    )
}

@Composable
private fun DashboardNavigationBar(selectedTab: DashboardTab, onSelect: (DashboardTab) -> Unit) {
    val colors = MaterialTheme.colorScheme
    NavigationBar(containerColor = colors.surfaceContainer) {
        DashboardTab.entries.forEach { tab ->
            NavigationBarItem(
                selected = selectedTab == tab,
                onClick = { onSelect(tab) },
                icon = { Icon(tab.icon, contentDescription = null) },
                label = { Text(tab.label, style = MaterialTheme.typography.labelMedium) },
                colors = NavigationBarItemDefaults.colors(
                    selectedIconColor = colors.onSecondaryContainer,
                    selectedTextColor = colors.onSurface,
                    indicatorColor = colors.secondaryContainer,
                    unselectedIconColor = colors.onSurfaceVariant,
                    unselectedTextColor = colors.onSurfaceVariant
                )
            )
        }
    }
}

@Composable
private fun DashboardNavigationRail(
    selectedTab: DashboardTab,
    onSelect: (DashboardTab) -> Unit,
    hasAccount: Boolean,
    onAccount: () -> Unit,
    onAddDevice: () -> Unit
) {
    val colors = MaterialTheme.colorScheme
    NavigationRail(containerColor = colors.surfaceContainerLow) {
        IconButton(onClick = onAccount) {
            Icon(
                Icons.Rounded.Person,
                contentDescription = if (hasAccount) "切换账号" else "登录"
            )
        }
        Spacer(Modifier.height(12.dp))
        DashboardTab.entries.forEach { tab ->
            NavigationRailItem(
                selected = selectedTab == tab,
                onClick = { onSelect(tab) },
                icon = { Icon(tab.icon, contentDescription = null) },
                label = { Text(tab.label, style = MaterialTheme.typography.labelMedium) },
                alwaysShowLabel = true,
                colors = NavigationRailItemDefaults.colors(
                    selectedIconColor = colors.onSecondaryContainer,
                    selectedTextColor = colors.onSurface,
                    indicatorColor = colors.secondaryContainer,
                    unselectedIconColor = colors.onSurfaceVariant,
                    unselectedTextColor = colors.onSurfaceVariant
                )
            )
        }
        Spacer(Modifier.weight(1f))
        IconButton(onClick = onAddDevice) {
            Icon(Icons.Rounded.Add, contentDescription = "添加设备")
        }
    }
}

@Composable
private fun HeroCard(state: DashboardSummaryUiState) {
    val colors = MaterialTheme.colorScheme
    Card(
        shape = WaterShapeTokens.prominent,
        colors = CardDefaults.cardColors(containerColor = colors.primaryContainer),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(
            modifier = Modifier.fillMaxWidth().padding(WaterSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(4.dp)
        ) {
            Text(
                "可用额度",
                color = colors.onPrimaryContainer.copy(alpha = 0.72f),
                style = MaterialTheme.typography.labelMedium
            )
            Text(
                state.scoreTitle,
                color = colors.onPrimaryContainer,
                style = MaterialTheme.typography.displaySmall,
                fontWeight = FontWeight.Bold
            )
            Text(
                if (state.hasAccount) state.scoreSubtitle else "登录后查看额度与消费统计",
                color = colors.onPrimaryContainer.copy(alpha = 0.86f),
                style = MaterialTheme.typography.bodyMedium
            )
        }
    }
}

@OptIn(ExperimentalSharedTransitionApi::class)
@Composable
internal fun DeviceCard(
    state: DashboardSummaryUiState,
    syncing: Boolean,
    onFetchDevices: () -> Unit,
    onAddDevice: () -> Unit,
    onEditDevice: (String, String) -> Unit,
    onRemoveDevice: (String) -> Unit,
    onSelectDevice: (String) -> Unit,
    onStartDevice: (String) -> Unit,
    stoppingDeviceId: String?,
    onStopDevice: (String) -> Unit,
    waterControl: com.water.widget.WaterControlSession? = null,
    stopMessage: String? = null
) {
    val canStart = state.hasAccount && state.hasAppToken
    var editingDevice by remember { mutableStateOf<DeviceUiState?>(null) }
    var editedName by remember { mutableStateOf("") }
    var removingDevice by remember { mutableStateOf<DeviceUiState?>(null) }
    var movingDownDeviceId by remember { mutableStateOf<String?>(null) }
    val deviceBoundsTransform = remember {
        BoundsTransform { _, _ ->
            spring(
                dampingRatio = Spring.DampingRatioNoBouncy,
                stiffness = Spring.StiffnessMediumLow
            )
        }
    }
    Card(
        shape = WaterShapeTokens.card,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerLow),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(Modifier.fillMaxWidth().padding(WaterSpacing.lg)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("设备", style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.SemiBold)
                    Text(
                        if (state.devices.isEmpty()) {
                            "暂无设备"
                        } else {
                            "${state.devices.size} 台 · 点击卡片选择控制中心设备"
                        },
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                        style = MaterialTheme.typography.bodySmall
                    )
                }
                IconButton(onClick = onFetchDevices, enabled = state.hasAccount && !syncing) {
                    Icon(Icons.Rounded.Refresh, contentDescription = "同步设备")
                }
                IconButton(onClick = onAddDevice, enabled = state.hasAccount) {
                    Icon(Icons.Rounded.Add, contentDescription = "添加设备")
                }
            }
            Spacer(Modifier.height(12.dp))
            LookaheadScope {
                Column {
                    state.devices.forEach { device ->
                        key(device.id) {
                            val layer = when {
                                device.id == movingDownDeviceId -> 2f
                                device.isControlCenterDevice -> 0f
                                else -> 1f
                            }
                            DeviceListItem(
                                device = device,
                                canStart = canStart,
                                modifier = Modifier
                                    .zIndex(layer)
                                    .animateBounds(
                                        lookaheadScope = this@LookaheadScope,
                                        modifier = Modifier.fillMaxWidth(),
                                        boundsTransform = deviceBoundsTransform
                                    ),
                                onSelect = {
                                    if (!device.isControlCenterDevice) {
                                        movingDownDeviceId = state.devices
                                            .firstOrNull(DeviceUiState::isControlCenterDevice)
                                            ?.id
                                    }
                                    onSelectDevice(device.id)
                                },
                                onManage = {
                                    editingDevice = device
                                    editedName = device.name
                                },
                                onStart = { onStartDevice(device.id) },
                                stopping = stoppingDeviceId == device.id,
                                starting = waterControl?.deviceId == device.id && waterControl.starting,
                                running = waterControl?.deviceId == device.id && !waterControl.starting,
                                onStop = { onStopDevice(device.id) }
                            )
                            Spacer(Modifier.height(WaterSpacing.md))
                        }
                    }
                }
            }
            stopMessage?.let {
                Text(it, color = MaterialTheme.colorScheme.error,
                    style = MaterialTheme.typography.bodySmall)
            }
            if (!state.hasAccount || !state.hasAppToken || state.devices.isEmpty()) {
                ConfigurationNotice(state = state)
            }
        }
    }
    editingDevice?.let { device ->
        val canRemove = waterControl?.deviceId != device.id && stoppingDeviceId != device.id
        AlertDialog(
            onDismissRequest = { editingDevice = null },
            title = { Text("管理设备", fontWeight = FontWeight.Bold) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text(device.id, color = MaterialTheme.colorScheme.onSurfaceVariant,
                        style = MaterialTheme.typography.bodySmall)
                    OutlinedTextField(
                        value = editedName,
                        onValueChange = { editedName = it },
                        modifier = Modifier.fillMaxWidth(),
                        label = { Text("显示名称") },
                        singleLine = true
                    )
                    if (!canRemove) Text("请先停止接水，再移除设备", color = MaterialTheme.colorScheme.onSurfaceVariant)
                }
            },
            confirmButton = {
                Button(onClick = {
                    onEditDevice(device.id, editedName)
                    editingDevice = null
                }) { Text("保存") }
            },
            dismissButton = {
                TextButton(onClick = {
                    editingDevice = null
                    removingDevice = device
                }, enabled = canRemove) {
                    Icon(Icons.Rounded.DeleteOutline, contentDescription = null)
                    Text("移除")
                }
            }
        )
    }
    removingDevice?.let { device ->
        AlertDialog(
            onDismissRequest = { removingDevice = null },
            title = { Text("移除 ${device.name}？") },
            text = { Text("将从此手机移除设备，并取消官方账号中的收藏。") },
            confirmButton = {
                Button(onClick = {
                    removingDevice = null
                    onRemoveDevice(device.id)
                }, enabled = waterControl?.deviceId != device.id && stoppingDeviceId != device.id) { Text("移除") }
            },
            dismissButton = { TextButton(onClick = { removingDevice = null }) { Text("取消") } }
        )
    }
}

@Composable
private fun DeviceListItem(
    device: DeviceUiState,
    canStart: Boolean,
    modifier: Modifier = Modifier,
    onSelect: () -> Unit,
    onManage: () -> Unit,
    onStart: () -> Unit,
    stopping: Boolean,
    starting: Boolean,
    running: Boolean,
    onStop: () -> Unit
) {
    val colors = MaterialTheme.colorScheme
    val containerColor by animateColorAsState(
        targetValue = if (device.isControlCenterDevice) {
            colors.primaryContainer
        } else {
            colors.surfaceContainerHigh
        },
        animationSpec = WaterMotion.colorStandard,
        label = "deviceCardColor"
    )
    Card(
        onClick = onSelect,
        modifier = modifier,
        shape = WaterShapeTokens.card,
        colors = CardDefaults.cardColors(containerColor = containerColor),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Row(
            modifier = Modifier.padding(WaterSpacing.md),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                Text(
                    device.name,
                    color = colors.onSurface,
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.SemiBold,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis
                )
                Text(device.id, color = colors.onSurfaceVariant,
                    style = MaterialTheme.typography.bodySmall,
                    maxLines = 1, overflow = TextOverflow.Ellipsis)
                if (device.isControlCenterDevice) {
                    Surface(
                        shape = WaterShapeTokens.compact,
                        color = colors.primary,
                        contentColor = colors.onPrimary
                    ) {
                        Row(
                            modifier = Modifier.padding(horizontal = 7.dp, vertical = 3.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(3.dp)
                        ) {
                            Icon(
                                Icons.Rounded.Check,
                                contentDescription = null,
                                modifier = Modifier.size(12.dp)
                            )
                            Text("控制中心默认", style = MaterialTheme.typography.labelSmall,
                                fontWeight = FontWeight.SemiBold)
                        }
                    }
                }
            }
            IconButton(onClick = onManage) {
                Icon(Icons.Rounded.MoreVert, contentDescription = "管理设备")
            }
            Button(
                onClick = if (running) onStop else onStart,
                enabled = canStart && !starting && !stopping
            ) {
                Text(if (running || stopping) "停止" else "启动")
            }
        }
    }
}

@Composable
private fun ConfigurationNotice(state: DashboardSummaryUiState) {
    val (title, detail) = when {
        !state.hasAccount -> "尚未登录账号" to "登录账号后，完成用水登录即可同步设备并使用出水控制。"
        !state.hasAppToken -> "尚未完成用水登录" to "使用同一手机号再次短信登录并选择“用水登录”，完成后即可使用设备。"
        else -> "暂无设备" to "点击右上角加号添加设备。"
    }
    Surface(shape = WaterShapeTokens.compact, color = MaterialTheme.colorScheme.secondaryContainer) {
        Row(Modifier.padding(WaterSpacing.md), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Rounded.Settings, contentDescription = null, tint = MaterialTheme.colorScheme.onSecondaryContainer, modifier = Modifier.size(18.dp))
            Column(Modifier.padding(start = 10.dp)) {
                Text(title, color = MaterialTheme.colorScheme.onSecondaryContainer,
                    style = MaterialTheme.typography.titleSmall,
                    fontWeight = FontWeight.SemiBold)
                Text(detail, color = MaterialTheme.colorScheme.onSecondaryContainer,
                    style = MaterialTheme.typography.bodySmall)
            }
        }
    }
}

@Composable
private fun MineTab(
    state: DashboardSummaryUiState,
    onLogin: () -> Unit,
    onPointsLogin: () -> Unit,
    onAccounts: () -> Unit,
    onSwitchAccount: () -> Unit,
    onScores: () -> Unit,
    onWallet: () -> Unit,
    themeMode: AppThemeMode,
    onOpenAppearanceSettings: () -> Unit,
    onOpenSupport: () -> Unit,
    updateStatus: String,
    autoUpdateLabel: String,
    onCheckUpdate: () -> Unit,
    onUpdateSettings: () -> Unit,
    onProject: () -> Unit
) {
    MineAccountCard(
        state = state,
        onSwitchAccount = onSwitchAccount,
        onWaterLogin = onLogin,
        onPointsLogin = onPointsLogin
    )
    SettingsGroup("账户与资金") {
        SettingsRow(Icons.Rounded.Person, "账户管理", "切换账号、删除或复制登录信息", onAccounts)
        HorizontalDivider(Modifier.padding(horizontal = 16.dp), color = MaterialTheme.colorScheme.outlineVariant)
        SettingsRow(Icons.Rounded.CheckCircle, "积分与消费记录", "查看积分收支和接水花费", onScores)
        HorizontalDivider(Modifier.padding(horizontal = 16.dp), color = MaterialTheme.colorScheme.outlineVariant)
        SettingsRow(Icons.Rounded.AccountBalanceWallet, "钱包与充值",
            if (state.hasAppToken) "查看余额、充值与积分兑换" else "需要用水登录", onWallet)
    }
    SettingsGroup("自动任务") {
        AutoTaskSettings()
    }
    SettingsGroup("应用设置") {
        WaterUsageSettingsRow()
        HorizontalDivider(Modifier.padding(horizontal = 16.dp), color = MaterialTheme.colorScheme.outlineVariant)
        SettingsRow(Icons.Rounded.DarkMode, "外观设置", themeMode.label, onOpenAppearanceSettings)
        HorizontalDivider(Modifier.padding(horizontal = 16.dp), color = MaterialTheme.colorScheme.outlineVariant)
        SettingsRow(Icons.Rounded.Refresh, "检查更新", updateStatus, onCheckUpdate)
        HorizontalDivider(Modifier.padding(horizontal = 16.dp), color = MaterialTheme.colorScheme.outlineVariant)
        SettingsRow(Icons.Rounded.Settings, "自动检查更新", autoUpdateLabel, onUpdateSettings)
        HorizontalDivider(Modifier.padding(horizontal = 16.dp), color = MaterialTheme.colorScheme.outlineVariant)
        SettingsRow(Icons.Rounded.Home, "项目地址", "GitHub · nocookies111/life-798", onProject)
        HorizontalDivider(Modifier.padding(horizontal = 16.dp), color = MaterialTheme.colorScheme.outlineVariant)
        SettingsRow(Icons.Rounded.Favorite, "支持开发者", "通过爱发电支持开发与维护", onOpenSupport)
    }
    Text(
        text = "WaterWidget  v${BuildConfig.VERSION_NAME}",
        modifier = Modifier.fillMaxWidth().padding(top = 4.dp),
        color = MaterialTheme.colorScheme.onSurfaceVariant,
        style = MaterialTheme.typography.bodySmall
    )
}

@Composable
private fun MineAccountCard(
    state: DashboardSummaryUiState,
    onSwitchAccount: () -> Unit,
    onWaterLogin: () -> Unit,
    onPointsLogin: () -> Unit
) {
    val colors = MaterialTheme.colorScheme
    Card(
        shape = WaterShapeTokens.prominent,
        colors = CardDefaults.cardColors(containerColor = colors.primaryContainer),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(
            modifier = Modifier.fillMaxWidth().padding(WaterSpacing.lg),
            verticalArrangement = Arrangement.spacedBy(WaterSpacing.md)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(
                    modifier = Modifier.size(44.dp).clip(CircleShape).background(colors.primary),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        state.accountTitle.take(1),
                        color = colors.onPrimary,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold
                    )
                }
                Column(Modifier.weight(1f).padding(start = 12.dp)) {
                    Text(
                        "当前账号",
                        color = colors.onPrimaryContainer.copy(alpha = 0.72f),
                        style = MaterialTheme.typography.labelMedium
                    )
                    Text(
                        state.accountTitle,
                        color = colors.onPrimaryContainer,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.SemiBold,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
                TextButton(onClick = onSwitchAccount) {
                    Text(if (state.hasAccount) "切换账号" else "去登录", fontWeight = FontWeight.SemiBold)
                    if (state.hasAccount) {
                        Icon(
                            Icons.Rounded.KeyboardArrowDown,
                            contentDescription = null,
                            modifier = Modifier.size(18.dp)
                        )
                    }
                }
            }
            HorizontalDivider(color = colors.onPrimaryContainer.copy(alpha = 0.12f))
            LoginStatusRow(
                label = "用水登录",
                status = state.appLoginStatusText,
                actionLabel = if (state.hasAppToken) "重新登录" else "登录",
                onAction = onWaterLogin
            )
            LoginStatusRow(
                label = "积分登录",
                status = state.alipayLoginStatusText,
                actionLabel = if (state.hasAppToken) "重新登录" else "登录",
                onAction = onPointsLogin
            )
        }
    }
}

@Composable
private fun LoginStatusRow(
    label: String,
    status: String,
    actionLabel: String,
    onAction: () -> Unit
) {
    val colors = MaterialTheme.colorScheme
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(
                label,
                color = colors.onPrimaryContainer,
                style = MaterialTheme.typography.titleSmall,
                fontWeight = FontWeight.SemiBold
            )
            Text(
                status,
                color = colors.onPrimaryContainer.copy(alpha = 0.72f),
                style = MaterialTheme.typography.bodySmall
            )
        }
        TextButton(onClick = onAction) {
            Text(actionLabel, fontWeight = FontWeight.SemiBold)
        }
    }
}

@Composable
private fun PersonalUsageSummary(usage: WaterUsageUiState) {
    InfoCard(title = "消费统计", subtitle = usage.syncNote) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
            UsageSummaryItem("今日", usage.todayCostText, usage.todayWaterText.takeIf { usage.showWaterEstimate }, Modifier.fillMaxWidth())
            UsageSummaryItem("本月", usage.monthCostText, usage.monthWaterText.takeIf { usage.showWaterEstimate }, Modifier.fillMaxWidth())
            UsageSummaryItem("本年", usage.yearCostText, usage.yearWaterText.takeIf { usage.showWaterEstimate }, Modifier.fillMaxWidth())
        }
        if (usage.showWaterEstimate) {
            Text("水量按统一比例估算，不区分设备", Modifier.padding(top = 8.dp),
                style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
}

@Composable
private fun UsageSummaryItem(label: String, cost: String, water: String?, modifier: Modifier = Modifier) {
    Surface(modifier = modifier, shape = WaterShapeTokens.card,
        color = MaterialTheme.colorScheme.primaryContainer.copy(alpha = 0.62f)) {
        Column(Modifier.padding(horizontal = WaterSpacing.md, vertical = WaterSpacing.md), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(label, color = MaterialTheme.colorScheme.onPrimaryContainer,
                style = MaterialTheme.typography.labelMedium)
            Text(cost, color = MaterialTheme.colorScheme.onPrimaryContainer,
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.Bold)
            if (water != null) Text(water, color = MaterialTheme.colorScheme.onPrimaryContainer,
                style = MaterialTheme.typography.bodySmall)
        }
    }
}

@Composable
private fun SettingsGroup(title: String, content: @Composable ColumnScope.() -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(title, Modifier.padding(start = 4.dp),
            style = MaterialTheme.typography.titleSmall,
            fontWeight = FontWeight.SemiBold,
            color = MaterialTheme.colorScheme.onSurfaceVariant)
        Surface(shape = WaterShapeTokens.card, color = MaterialTheme.colorScheme.surfaceContainerLow) {
            Column(content = content)
        }
    }
}

@Composable
internal fun SettingsRow(icon: androidx.compose.ui.graphics.vector.ImageVector, title: String, subtitle: String, onClick: () -> Unit) {
    Surface(onClick = onClick, color = Color.Transparent, modifier = Modifier.fillMaxWidth()) {
        Row(Modifier.padding(16.dp), verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(40.dp).clip(WaterShapeTokens.card).background(MaterialTheme.colorScheme.secondaryContainer), contentAlignment = Alignment.Center) {
                Icon(icon, contentDescription = null, tint = MaterialTheme.colorScheme.onSecondaryContainer)
            }
            Column(Modifier.weight(1f).padding(start = 13.dp)) {
                Text(title, style = MaterialTheme.typography.bodyLarge)
                Text(subtitle, color = MaterialTheme.colorScheme.onSurfaceVariant,
                    style = MaterialTheme.typography.bodySmall)
            }
            Icon(Icons.AutoMirrored.Rounded.ArrowForwardIos, contentDescription = null, tint = MaterialTheme.colorScheme.onSurfaceVariant, modifier = Modifier.size(15.dp))
        }
    }
}

@Composable
private fun AccountSwitcherDialog(accounts: List<DashboardAccountUiState>, onDismiss: () -> Unit, onSelect: (String) -> Unit) {
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("切换账号", fontWeight = FontWeight.Bold) },
        text = {
            Column(Modifier.verticalScroll(rememberScrollState()).selectableGroup(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("选择当前使用的账号", color = MaterialTheme.colorScheme.onSurfaceVariant,
                    style = MaterialTheme.typography.bodySmall)
                Spacer(Modifier.height(2.dp))
                accounts.forEach { account ->
                    Surface(
                        shape = WaterShapeTokens.card,
                        color = if (account.isCurrent) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceContainerHigh,
                        modifier = Modifier.fillMaxWidth().selectable(
                            selected = account.isCurrent,
                            role = Role.RadioButton,
                            onClick = { onSelect(account.phone) }
                        )
                    ) {
                        Row(Modifier.padding(WaterSpacing.md), verticalAlignment = Alignment.CenterVertically) {
                            Box(Modifier.size(32.dp).clip(CircleShape).background(MaterialTheme.colorScheme.surface), contentAlignment = Alignment.Center) {
                                Text(account.title.take(1), fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.primary)
                            }
                            Column(Modifier.weight(1f).padding(start = 10.dp)) {
                                Text(account.title, style = MaterialTheme.typography.titleSmall,
                                    fontWeight = FontWeight.SemiBold)
                                Text(account.subtitle, color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    style = MaterialTheme.typography.bodySmall)
                            }
                            if (account.isCurrent) Icon(Icons.Rounded.Check, contentDescription = "当前账号", tint = MaterialTheme.colorScheme.primary)
                        }
                    }
                }
            }
        },
        confirmButton = { TextButton(onClick = onDismiss) { Text("取消") } },
        shape = WaterShapeTokens.prominent
    )
}

@Composable
private fun AppearanceSettingsDialog(
    mode: AppThemeMode,
    dynamicColor: Boolean,
    onDismiss: () -> Unit,
    onModeSelect: (AppThemeMode) -> Unit,
    onDynamicColorChange: (Boolean) -> Unit
) {
    AlertDialog(
        onDismissRequest = onDismiss,
        icon = { Icon(Icons.Rounded.Palette, contentDescription = null, tint = MaterialTheme.colorScheme.primary) },
        title = { Text("外观设置", fontWeight = FontWeight.Bold) },
        text = {
            Column(Modifier.selectableGroup(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("显示模式", color = MaterialTheme.colorScheme.onSurfaceVariant,
                    style = MaterialTheme.typography.bodySmall)
                AppThemeMode.entries.forEach { item ->
                    Surface(
                        shape = WaterShapeTokens.compact,
                        color = if (item == mode) MaterialTheme.colorScheme.primaryContainer else MaterialTheme.colorScheme.surfaceVariant,
                        modifier = Modifier.fillMaxWidth().selectable(
                            selected = item == mode,
                            role = Role.RadioButton,
                            onClick = { onModeSelect(item) }
                        )
                    ) {
                        Row(Modifier.padding(horizontal = WaterSpacing.md, vertical = WaterSpacing.md), verticalAlignment = Alignment.CenterVertically) {
                            Text(item.label, modifier = Modifier.weight(1f), fontWeight = if (item == mode) FontWeight.SemiBold else FontWeight.Normal)
                            if (item == mode) Icon(Icons.Rounded.Check, contentDescription = "已选中", tint = MaterialTheme.colorScheme.primary)
                        }
                    }
                }
                HorizontalDivider(Modifier.padding(vertical = 4.dp), color = MaterialTheme.colorScheme.outlineVariant)
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("动态取色", style = MaterialTheme.typography.titleSmall)
                        Text("使用系统壁纸配色（Android 12+）",
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            style = MaterialTheme.typography.bodySmall)
                    }
                    Switch(checked = dynamicColor, onCheckedChange = onDynamicColorChange)
                }
            }
        },
        confirmButton = { TextButton(onClick = onDismiss) { Text("完成") } },
        shape = WaterShapeTokens.prominent
    )
}

@Composable
private fun SupportDeveloperDialog(onOpenLink: (String) -> Unit, onDismiss: () -> Unit) {
    AlertDialog(
        onDismissRequest = onDismiss,
        icon = { Icon(Icons.Rounded.Favorite, contentDescription = null, tint = MaterialTheme.colorScheme.tertiary) },
        title = { Text("支持开发者", fontWeight = FontWeight.Bold) },
        text = {
            Column(
                modifier = Modifier.verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(12.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text("通过爱发电支持后续开发与维护，感谢你的支持！",
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    style = MaterialTheme.typography.bodyMedium)
                Image(
                    painter = painterResource(R.drawable.reward_afdian),
                    contentDescription = "爱发电赞助二维码海报",
                    contentScale = ContentScale.Fit,
                    modifier = Modifier.fillMaxWidth().height(280.dp).clip(WaterShapeTokens.card)
                )
                TextButton(onClick = { onOpenLink("https://afdian.com/a/liaoruo") }) {
                    Text("查看爱发电主页")
                }
            }
        },
        confirmButton = {
            Button(
                onClick = { onOpenLink("https://afdian.com/order/create?user_id=752a8cca967311ee8f0652540025c377&remark=&affiliate_code=") }
            ) {
                Text("前往赞助")
            }
        },
        dismissButton = { TextButton(onClick = onDismiss) { Text("关闭") } },
        shape = WaterShapeTokens.prominent
    )
}

@Composable
private fun InfoCard(title: String, subtitle: String, content: @Composable ColumnScope.() -> Unit) {
    Card(
        shape = WaterShapeTokens.card,
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceContainerLow),
        elevation = CardDefaults.cardElevation(defaultElevation = 0.dp)
    ) {
        Column(Modifier.fillMaxWidth().padding(WaterSpacing.lg)) {
            Text(title, style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold, color = MaterialTheme.colorScheme.onSurface)
            if (subtitle.isNotBlank()) {
                Text(subtitle, style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant)
                Spacer(Modifier.height(14.dp))
            } else {
                Spacer(Modifier.height(12.dp))
            }
            content()
        }
    }
}

@Preview(showBackground = true)
@Composable
private fun DashboardPreview() {
    WaterTheme {
        DashboardScreen(
            state = DashboardUiState(summary = DashboardSummaryUiState("测试账户", "设备控制已连接", "2380", "≈2.38元可用", true, true, true, 2, listOf(DeviceUiState("device-001", "一号饮水机"), DeviceUiState("device-002", "二号饮水机")))),
            onLogin = {},
            onAccounts = {},
            themeMode = AppThemeMode.SYSTEM,
            onThemeModeChange = {},
            onRunTasks = {},
            onScores = {},
            onWallet = {},
            onSelectAccount = {},
            onFetchDevices = {},
            onRefreshHome = {},
            onAddDevice = {},
            onEditDevice = { _, _ -> },
            onRemoveDevice = {},
            onSelectDevice = {},
            onStartDevice = {}
        )
    }
}

