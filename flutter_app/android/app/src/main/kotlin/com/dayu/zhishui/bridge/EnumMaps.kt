package com.dayu.zhishui.bridge

import com.dayu.zhishui.AppThemeMode
import com.dayu.zhishui.AutoUpdateCheck
import com.dayu.zhishui.TaskLanePhase
import com.dayu.zhishui.TaskRunResult
import com.dayu.zhishui.TokenValidity
import com.dayu.zhishui.bridge.pigeon.AppThemeModeEnum
import com.dayu.zhishui.bridge.pigeon.AutoUpdateCheckEnum
import com.dayu.zhishui.bridge.pigeon.TaskLanePhaseEnum
import com.dayu.zhishui.bridge.pigeon.TaskRunResultEnum
import com.dayu.zhishui.bridge.pigeon.TokenValidityEnum

// 核心枚举 -> Pigeon 枚举 映射（纯适配）。

fun TokenValidity.toPigeon(): TokenValidityEnum = when (this) {
    TokenValidity.UNCHECKED -> TokenValidityEnum.UNCHECKED
    TokenValidity.CHECKING -> TokenValidityEnum.CHECKING
    TokenValidity.VALID -> TokenValidityEnum.VALID
    TokenValidity.EXPIRED -> TokenValidityEnum.EXPIRED
    TokenValidity.FAILED -> TokenValidityEnum.FAILED
}

fun TaskLanePhase.toPigeon(): TaskLanePhaseEnum = when (this) {
    TaskLanePhase.PREPARING -> TaskLanePhaseEnum.PREPARING
    TaskLanePhase.LOADING -> TaskLanePhaseEnum.LOADING
    TaskLanePhase.SIGNING_IN -> TaskLanePhaseEnum.SIGNING_IN
    TaskLanePhase.LOADING_MISSIONS -> TaskLanePhaseEnum.LOADING_MISSIONS
    TaskLanePhase.RUNNING_MISSION -> TaskLanePhaseEnum.RUNNING_MISSION
    TaskLanePhase.WAITING -> TaskLanePhaseEnum.WAITING
    TaskLanePhase.COMPLETED -> TaskLanePhaseEnum.COMPLETED
    TaskLanePhase.FAILED -> TaskLanePhaseEnum.FAILED
}

fun TaskRunResult.toPigeon(): TaskRunResultEnum = when (this) {
    TaskRunResult.NONE -> TaskRunResultEnum.NONE
    TaskRunResult.COMPLETED -> TaskRunResultEnum.COMPLETED
    TaskRunResult.PARTIAL -> TaskRunResultEnum.PARTIAL
    TaskRunResult.CANCELLED -> TaskRunResultEnum.CANCELLED
    TaskRunResult.FAILED -> TaskRunResultEnum.FAILED
}

fun AppThemeMode.toPigeon(): AppThemeModeEnum = when (this) {
    AppThemeMode.SYSTEM -> AppThemeModeEnum.SYSTEM
    AppThemeMode.LIGHT -> AppThemeModeEnum.LIGHT
    AppThemeMode.DARK -> AppThemeModeEnum.DARK
}

fun AppThemeModeEnum.toCore(): AppThemeMode = when (this) {
    AppThemeModeEnum.SYSTEM -> AppThemeMode.SYSTEM
    AppThemeModeEnum.LIGHT -> AppThemeMode.LIGHT
    AppThemeModeEnum.DARK -> AppThemeMode.DARK
}

fun AutoUpdateCheck.toPigeon(): AutoUpdateCheckEnum = when (this) {
    AutoUpdateCheck.OFF -> AutoUpdateCheckEnum.OFF
    AutoUpdateCheck.ON_OPEN -> AutoUpdateCheckEnum.ON_OPEN
    AutoUpdateCheck.DAILY -> AutoUpdateCheckEnum.DAILY
    AutoUpdateCheck.WEEKLY -> AutoUpdateCheckEnum.WEEKLY
}

fun AutoUpdateCheckEnum.toCore(): AutoUpdateCheck = when (this) {
    AutoUpdateCheckEnum.OFF -> AutoUpdateCheck.OFF
    AutoUpdateCheckEnum.ON_OPEN -> AutoUpdateCheck.ON_OPEN
    AutoUpdateCheckEnum.DAILY -> AutoUpdateCheck.DAILY
    AutoUpdateCheckEnum.WEEKLY -> AutoUpdateCheck.WEEKLY
}
