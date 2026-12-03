package com.water.widget

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.PersistableBundle
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.lifecycleScope
import com.water.widget.ui.AccountCardState
import com.water.widget.ui.AccountsScreen
import com.water.widget.ui.WaterTheme
import kotlinx.coroutines.launch

class AccountsActivity : ComponentActivity() {
    private var accounts by mutableStateOf<List<AccountCardState>>(emptyList())
    private var dialog by mutableStateOf<DialogState?>(null)
    private data class CheckedLogin(val token: String, val status: TokenValidity)
    private val loginStates = mutableMapOf<Pair<String, Boolean>, CheckedLogin>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        UI.applySystemBarAppearance(this, ThemeSettings.isDark(this))
        refresh()
        setContent {
            WaterTheme(mode = ThemeSettings.mode(this), dynamicColor = ThemeSettings.dynamicColor(this)) {
                val login = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) {
                    if (it.resultCode == RESULT_OK) toast("登录已保存；同一手机号的两项状态会显示在同一账户中")
                    refresh()
                }
                AccountsScreen(
                    accounts = accounts,
                    onSmsLogin = { login.launch(Intent(this, LoginActivity::class.java)) },
                    onSetCurrent = { AccountStore.setCurrent(this, it); refresh(); toast("已切换当前账户") },
                    onRevealToken = { phone, app -> dialog = DialogState.Reveal(phone, app) },
                    onDelete = { phone -> dialog = DialogState.Delete(phone) },
                    onCheckLogin = { phone -> AccountStore.get(this, phone)?.let(::checkLogins) },
                    onRelogin = { phone, app -> login.launch(LoginActivity.reloginIntent(this, phone, app)) },
                    onBack = { finish() }
                )
                RenderDialog()
            }
        }
        lifecycleScope.launch { LoginStatusStore.changes.collect { refresh() } }
    }

    override fun onResume() {
        super.onResume()
        refresh()
        AccountStore.list(this).forEach(::checkLogins)
    }

    @androidx.compose.runtime.Composable
    private fun RenderDialog() {
        when (val state = dialog) {
            is DialogState.Reveal -> {
                val account = AccountStore.get(this, state.phone)
                val token = if (state.app) account?.appToken.orEmpty() else account?.token.orEmpty()
                AlertDialog(
                    onDismissRequest = { dialog = null },
                    shape = com.water.widget.ui.WaterShapeTokens.prominent,
                    containerColor = androidx.compose.material3.MaterialTheme.colorScheme.surface,
                    title = { Text(if (state.app) "用水登录信息" else "积分登录信息") },
                    text = { Text("这是一段敏感登录信息，请勿发送给他人或粘贴到不可信应用。\n\n$token") },
                    confirmButton = { TextButton(onClick = { copySensitive(token); dialog = null }) { Text("复制登录信息") } },
                    dismissButton = { TextButton(onClick = { dialog = null }) { Text("关闭") } }
                )
            }
            is DialogState.Delete -> AlertDialog(
                onDismissRequest = { dialog = null },
                shape = com.water.widget.ui.WaterShapeTokens.prominent,
                containerColor = androidx.compose.material3.MaterialTheme.colorScheme.surface,
                title = { Text("删除账户") },
                text = { Text("确认删除 ${state.phone}？将移除本机保存的登录信息和设备，不影响官方账号。") },
                confirmButton = { TextButton(onClick = { AccountStore.remove(this, state.phone); dialog = null; refresh(); toast("已删除") }) { Text("删除") } },
                dismissButton = { TextButton(onClick = { dialog = null }) { Text("取消") } }
            )
            null -> Unit
        }
    }

    private fun refresh() {
        val current = AccountStore.getCurrent(this)?.phone
        accounts = AccountStore.list(this).map { account ->
            AccountCardState(
                phone = account.phone.orEmpty(),
                title = account.toString(),
                current = account.phone == current,
                alipayToken = account.token.orEmpty(),
                appToken = account.appToken.orEmpty(),
                alipayStatus = LoginStatusStore.status(account, false),
                appStatus = LoginStatusStore.status(account, true),
                deviceSummary = account.rememberedDevices()
                    .takeIf { it.isNotEmpty() }
                    ?.let { "${it.size} 台设备" }
                    ?: "暂无设备"
            )
        }
    }

    private fun checkLogins(account: Account) {
        listOf(false, true).forEach { app ->
            val token = (if (app) account.appToken else account.token).orEmpty()
            if (token.isBlank()) return@forEach
            val key = account.phone to app
            if (loginStates[key]?.let { it.token == token && it.status == TokenValidity.CHECKING } == true) return@forEach
            val checking = CheckedLogin(token, TokenValidity.CHECKING)
            loginStates[key] = checking
            LoginStatusStore.record(account, app, TokenValidity.CHECKING)
            val callback = IlifeApi.JsonCallback { json, _ ->
                runOnUiThread {
                    if (loginStates[key] !== checking) return@runOnUiThread
                    val current = AccountStore.get(this, account.phone) ?: return@runOnUiThread
                    if ((if (app) current.appToken else current.token) != token) return@runOnUiThread
                    loginStates[key] = CheckedLogin(token, TokenValidity.from(json))
                    LoginStatusStore.record(current, app, TokenValidity.from(json))
                }
            }
            if (app) IlifeApi.accountStatWithToken(token, account.uid, callback)
            else IlifeApi.missionLstWithToken(token, false, callback)
        }
    }

    private fun copySensitive(text: String) {
        val clip = ClipData.newPlainText("sensitive credential", text)
        clip.description.extras = PersistableBundle().apply { putBoolean("android.content.extra.IS_SENSITIVE", true) }
        (getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager).setPrimaryClip(clip)
        toast("已复制敏感凭据")
    }

    private fun toast(message: String) = Toast.makeText(this, message, Toast.LENGTH_SHORT).show()
    private fun toastLong(message: String) = Toast.makeText(this, message, Toast.LENGTH_LONG).show()

    private sealed interface DialogState {
        data class Reveal(val phone: String, val app: Boolean) : DialogState
        data class Delete(val phone: String) : DialogState
    }
}
