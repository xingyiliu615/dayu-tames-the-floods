package com.water.widget.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.widthIn
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

/** MD3 window width classes used by the app. */
enum class WaterWidthSizeClass { COMPACT, MEDIUM, EXPANDED }

object WaterBreakpoints {
    val medium: Dp = 600.dp
    val expanded: Dp = 840.dp
    val contentMaxWidth: Dp = 1040.dp
    val readingMaxWidth: Dp = 640.dp
}

/**
 * Centers content and caps its width so large windows keep readable line lengths.
 */
@Composable
fun WaterContentContainer(
    modifier: Modifier = Modifier,
    maxWidth: Dp = WaterBreakpoints.contentMaxWidth,
    verticalArrangement: Arrangement.Vertical = Arrangement.Top,
    content: @Composable ColumnScope.() -> Unit
) {
    BoxWithConstraints(modifier = modifier.fillMaxWidth()) {
        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.TopCenter) {
            Column(
                modifier = Modifier.widthIn(max = maxWidth).fillMaxWidth(),
                verticalArrangement = verticalArrangement,
                content = content
            )
        }
    }
}

/**
 * Resolves the current width class and applies the MD3 content width cap in one step.
 */
@Composable
fun WaterResponsiveLayout(
    modifier: Modifier = Modifier,
    maxWidth: Dp = WaterBreakpoints.contentMaxWidth,
    verticalArrangement: Arrangement.Vertical = Arrangement.Top,
    content: @Composable ColumnScope.(WaterWidthSizeClass) -> Unit
) {
    BoxWithConstraints(modifier = modifier.fillMaxWidth()) {
        // 注意：这里必须用 BoxWithConstraintsScope 的实际约束宽度 this.maxWidth，
        // 而不是函数参数 maxWidth（默认 1040.dp），否则尺寸分级恒为 EXPANDED，
        // 手机竖屏也会被误判为宽屏而切成两栏。
        val sizeClass = when {
            this.maxWidth < WaterBreakpoints.medium -> WaterWidthSizeClass.COMPACT
            this.maxWidth < WaterBreakpoints.expanded -> WaterWidthSizeClass.MEDIUM
            else -> WaterWidthSizeClass.EXPANDED
        }
        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.TopCenter) {
            Column(
                Modifier.widthIn(max = maxWidth).fillMaxWidth(),
                verticalArrangement = verticalArrangement
            ) {
                content(sizeClass)
            }
        }
    }
}

/**
 * MD3 canonical two-pane row used on medium and expanded windows.
 */
@Composable
fun WaterTwoPane(
    modifier: Modifier = Modifier,
    gap: Dp = 16.dp,
    primary: @Composable ColumnScope.() -> Unit,
    secondary: @Composable ColumnScope.() -> Unit
) {
    Row(
        modifier = modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(gap),
        verticalAlignment = Alignment.Top
    ) {
        Column(
            modifier = Modifier.weight(1f),
            verticalArrangement = Arrangement.spacedBy(gap),
            content = primary
        )
        Column(
            modifier = Modifier.weight(1f),
            verticalArrangement = Arrangement.spacedBy(gap),
            content = secondary
        )
    }
}
