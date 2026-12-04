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
import org.junit.Assert.assertEquals
import org.junit.Test

class EnumMapsTest {
    @Test
    fun tokenValidity_mapsAll() {
        assertEquals(TokenValidityEnum.UNCHECKED, TokenValidity.UNCHECKED.toPigeon())
        assertEquals(TokenValidityEnum.CHECKING, TokenValidity.CHECKING.toPigeon())
        assertEquals(TokenValidityEnum.VALID, TokenValidity.VALID.toPigeon())
        assertEquals(TokenValidityEnum.EXPIRED, TokenValidity.EXPIRED.toPigeon())
        assertEquals(TokenValidityEnum.FAILED, TokenValidity.FAILED.toPigeon())
    }

    @Test
    fun taskLanePhase_mapsAll() {
        assertEquals(TaskLanePhaseEnum.PREPARING, TaskLanePhase.PREPARING.toPigeon())
        assertEquals(TaskLanePhaseEnum.LOADING, TaskLanePhase.LOADING.toPigeon())
        assertEquals(TaskLanePhaseEnum.SIGNING_IN, TaskLanePhase.SIGNING_IN.toPigeon())
        assertEquals(TaskLanePhaseEnum.LOADING_MISSIONS, TaskLanePhase.LOADING_MISSIONS.toPigeon())
        assertEquals(TaskLanePhaseEnum.RUNNING_MISSION, TaskLanePhase.RUNNING_MISSION.toPigeon())
        assertEquals(TaskLanePhaseEnum.WAITING, TaskLanePhase.WAITING.toPigeon())
        assertEquals(TaskLanePhaseEnum.COMPLETED, TaskLanePhase.COMPLETED.toPigeon())
        assertEquals(TaskLanePhaseEnum.FAILED, TaskLanePhase.FAILED.toPigeon())
    }

    @Test
    fun taskRunResult_mapsAll() {
        assertEquals(TaskRunResultEnum.NONE, TaskRunResult.NONE.toPigeon())
        assertEquals(TaskRunResultEnum.COMPLETED, TaskRunResult.COMPLETED.toPigeon())
        assertEquals(TaskRunResultEnum.PARTIAL, TaskRunResult.PARTIAL.toPigeon())
        assertEquals(TaskRunResultEnum.CANCELLED, TaskRunResult.CANCELLED.toPigeon())
        assertEquals(TaskRunResultEnum.FAILED, TaskRunResult.FAILED.toPigeon())
    }

    @Test
    fun appThemeMode_roundTrip() {
        AppThemeMode.entries.forEach {
            assertEquals(it, it.toPigeon().toCore())
        }
    }

    @Test
    fun autoUpdateCheck_roundTrip() {
        AutoUpdateCheck.entries.forEach {
            assertEquals(it, it.toPigeon().toCore())
        }
    }
}
