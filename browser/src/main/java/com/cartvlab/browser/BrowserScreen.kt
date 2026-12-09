package com.cartvlab.browser

import android.Manifest
import android.os.Build
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import com.cartvlab.core.designsystem.*
import kotlinx.coroutines.launch

@Composable
fun BrowserScreen(
    engine: BrowserEngine,
    state: BrowserState,
    fullscreen: View?,
    account: AccountBrowser,
    close: () -> Unit,
    restart: () -> Unit
) {
    val c = KhsTheme.colors
    var address by rememberSaveable { mutableStateOf("") }
    var menu by remember { mutableStateOf(false) }
    var clear by remember { mutableStateOf(false) }
    var message by remember { mutableStateOf<String?>(null) }
    val keyboard = LocalSoftwareKeyboardController.current
    val context = androidx.compose.ui.platform.LocalContext.current
    val scope = rememberCoroutineScope()
    val network = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) {
        message = if (it) "Local-network access granted." else "Local-network access denied."
    }

    LaunchedEffect(state.url) {
        if (state.url != "about:blank") {
            address = state.url
            message = null
        }
    }

    fun browse() {
        message = null
        engine.open(address)
        keyboard?.hide()
    }

    fun youtube() {
        engine.pause()
        if (!account.openYouTube()) message = "No browser is available. Install or enable Chrome or another compatible browser."
    }

    BackHandler {
        when {
            fullscreen != null -> engine.exitFullscreen()
            state.canBack -> engine.back()
            else -> close()
        }
    }

    if (fullscreen != null) {
        Box(Modifier.fillMaxSize().background(Color.Black)) {
            AndroidView(
                factory = { ctx ->
                    FrameLayout(ctx).apply {
                        (fullscreen.parent as? ViewGroup)?.removeView(fullscreen)
                        addView(fullscreen, FrameLayout.LayoutParams(-1, -1))
                    }
                },
                onRelease = { it.removeAllViews() },
                modifier = Modifier.fillMaxSize()
            )
            Row(
                Modifier.statusBarsPadding().padding(16.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Surface(
                    onClick = engine::exitFullscreen,
                    shape = CircleShape,
                    color = Color(0xCC161715),
                    contentColor = Color.White
                ) {
                    Text("Exit fullscreen", style = MaterialTheme.typography.labelLarge, modifier = Modifier.padding(horizontal = 16.dp, vertical = 10.dp))
                }
                Surface(
                    onClick = { engine.seekMedia(15.0) },
                    shape = CircleShape,
                    color = c.lime,
                    contentColor = c.limeInk
                ) {
                    Text("+15s ⏩", style = MaterialTheme.typography.labelLarge, modifier = Modifier.padding(horizontal = 16.dp, vertical = 10.dp))
                }
            }
        }
    } else {
        Scaffold(
            containerColor = c.canvas,
            topBar = {
                Row(
                    Modifier
                        .fillMaxWidth()
                        .statusBarsPadding()
                        .padding(horizontal = 16.dp, vertical = 10.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        Surface(
                            onClick = close,
                            shape = CircleShape,
                            color = c.surface,
                            contentColor = c.ink,
                            border = BorderStroke(1.dp, c.border),
                            modifier = Modifier.size(40.dp)
                        ) {
                            Box(contentAlignment = Alignment.Center) {
                                Icon(KhsIcons.Back, contentDescription = "Close", modifier = Modifier.size(18.dp))
                            }
                        }
                        Text("Browser & YouTube", style = MaterialTheme.typography.titleMedium)
                    }
                    Box {
                        Surface(
                            onClick = { menu = true },
                            shape = CircleShape,
                            color = c.surface,
                            contentColor = c.ink,
                            border = BorderStroke(1.dp, c.border)
                        ) {
                            Text("More", style = MaterialTheme.typography.labelMedium, modifier = Modifier.padding(horizontal = 14.dp, vertical = 9.dp))
                        }
                        DropdownMenu(expanded = menu, onDismissRequest = { menu = false }) {
                            DropdownMenuItem(text = { Text("Open in browser") }, onClick = {
                                menu = false; engine.pause()
                                if (!account.openWebsite(state.url.takeIf { BrowserUrlPolicy.isWebUrl(it) } ?: BrowserUrlPolicy.YOUTUBE))
                                    message = "No browser is available on this device."
                            })
                            DropdownMenuItem(text = { Text("Screenshot") }, onClick = {
                                menu = false
                                val window = (context as? android.app.Activity)?.window
                                if (window != null) scope.launch {
                                    kotlinx.coroutines.delay(300)
                                    val uri = com.cartvlab.core.common.Screenshots.captureAndSave(context, window, "Browser")
                                    message = if (uri != null) "Screenshot saved to gallery (Pictures/CarScreen Play)." else "Screenshot failed."
                                }
                            })
                            DropdownMenuItem(text = { Text("Offline browser test") }, onClick = { menu = false; engine.open(BrowserUrlPolicy.HELP) })
                            if (Build.VERSION.SDK_INT >= 37) DropdownMenuItem(
                                text = { Text("Allow local-network sites") },
                                onClick = { menu = false; network.launch(Manifest.permission.ACCESS_LOCAL_NETWORK) }
                            )
                            DropdownMenuItem(text = { Text("Clear embedded browsing data") }, onClick = { menu = false; clear = true })
                        }
                    }
                }
            }
        ) { padding ->
            Column(Modifier.fillMaxSize().padding(padding).imePadding()) {
                // Address bar + Go pill
                Row(
                    Modifier.padding(horizontal = 16.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    KhsTextField(
                        value = address,
                        onValueChange = { address = it },
                        label = "Website or search",
                        modifier = Modifier.weight(1f),
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Uri, imeAction = ImeAction.Go),
                        keyboardActions = KeyboardActions(onGo = { browse() })
                    )
                    KhsPrimaryButton(text = "Go", onClick = ::browse, enabled = state.alive)
                }

                // Compact navigation pills
                Row(
                    Modifier
                        .fillMaxWidth()
                        .horizontalScroll(rememberScrollState())
                        .padding(horizontal = 16.dp, vertical = 8.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    if (state.hasPage) {
                        KhsChoiceChip(label = "+15s", selected = true, onClick = { engine.seekMedia(15.0) })
                    }
                    KhsChoiceChip(label = "Back", selected = false, onClick = { if (state.canBack) engine.back() })
                    KhsChoiceChip(label = "Next", selected = false, onClick = { if (state.canForward) engine.forward() })
                    KhsChoiceChip(label = "Reload", selected = false, onClick = { if (state.hasPage) engine.reload() })
                    KhsChoiceChip(label = "YouTube", selected = state.url.contains("youtube.com"), onClick = { engine.open(BrowserUrlPolicy.YOUTUBE) })
                    KhsChoiceChip(label = "Sign in", selected = state.url.contains("accounts.google.com"), onClick = { engine.open(BrowserUrlPolicy.YOUTUBE_SIGN_IN) })
                }

                if (state.progress < 100 && state.hasPage) {
                    LinearProgressIndicator(
                        progress = { state.progress / 100f },
                        color = c.lime,
                        trackColor = c.surfaceAlt,
                        modifier = Modifier.fillMaxWidth().height(3.dp)
                    )
                }

                val notice = message ?: state.error ?: state.notice
                if (notice != null) {
                    Box(Modifier.padding(horizontal = 16.dp, vertical = 6.dp)) {
                        KhsStatusBanner(
                            text = notice,
                            tone = if (state.error != null) KhsCardTone.ERROR else KhsCardTone.SKY,
                            actionLabel = if (message != null) "Dismiss" else null,
                            onAction = if (message != null) { { message = null } } else null
                        )
                    }
                }

                if (!state.alive) {
                    Box(Modifier.padding(20.dp)) {
                        KhsPrimaryButton(text = "Restart browser", onClick = restart, modifier = Modifier.fillMaxWidth())
                    }
                } else {
                    Box(Modifier.fillMaxWidth().weight(1f)) {
                        if (state.hasPage) {
                            AndroidView(
                                factory = { engine.view.apply { (parent as? ViewGroup)?.removeView(this) } },
                                modifier = Modifier.fillMaxSize().clipToBounds(),
                                onRelease = { (it.parent as? ViewGroup)?.removeView(it) }
                            )
                        }
                        if (!state.hasPage) {
                            Column(
                                Modifier
                                    .fillMaxSize()
                                    .background(c.canvas)
                                    .verticalScroll(rememberScrollState())
                                    .padding(20.dp),
                                verticalArrangement = Arrangement.spacedBy(16.dp)
                            ) {
                                KhsCard(
                                    tone = KhsCardTone.LIME,
                                    shape = RoundedCornerShape(KhsRadius.Feature),
                                    padding = PaddingValues(24.dp)
                                ) {
                                    KhsBadge("SHARED CAR SESSION", containerColor = Color(0xFF161715), contentColor = Color.White)
                                    Text("Watch. Browse. Sign in.", style = MaterialTheme.typography.headlineLarge, color = Color(0xFF161715))
                                    Text(
                                        "Sign in to YouTube once here. The Android Auto car browser shares these exact cookies automatically.",
                                        style = MaterialTheme.typography.bodyMedium,
                                        color = Color(0xFF161715).copy(alpha = 0.82f)
                                    )
                                    KhsDarkButton(
                                        text = "Sign in to YouTube (shared with car screen)",
                                        onClick = { engine.open(BrowserUrlPolicy.YOUTUBE_SIGN_IN) },
                                        modifier = Modifier.fillMaxWidth()
                                    )
                                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                                        KhsOutlineButton(
                                            text = "Open YouTube",
                                            onClick = { engine.open(BrowserUrlPolicy.YOUTUBE) },
                                            borderColor = Color(0xFF161715),
                                            contentColor = Color(0xFF161715),
                                            modifier = Modifier.weight(1f)
                                        )
                                        KhsOutlineButton(
                                            text = "Chrome tab",
                                            onClick = ::youtube,
                                            borderColor = Color(0xFF161715),
                                            contentColor = Color(0xFF161715),
                                            modifier = Modifier.weight(1f)
                                        )
                                    }
                                }

                                InfoCard(
                                    title = "One sign-in for phone and car",
                                    body = "Sign in to Google / YouTube here. This browser and the Android Auto car-screen browser share the same cookies, so the car is signed in too. Use Clear embedded browsing data in More to sign out.",
                                    tone = KhsCardTone.MINT
                                )
                                InfoCard(
                                    title = "Android Auto",
                                    body = "On the car screen open CarScreen Play, tap Menu, then YouTube or Web browser.",
                                    tone = KhsCardTone.SKY
                                )
                                KhsOutlineButton(
                                    text = "Offline browser test",
                                    onClick = { engine.open(BrowserUrlPolicy.HELP) },
                                    modifier = Modifier.fillMaxWidth()
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    if (clear) {
        AlertDialog(
            onDismissRequest = { clear = false },
            shape = RoundedCornerShape(KhsRadius.Card),
            title = { Text("Clear embedded browsing data?", style = MaterialTheme.typography.titleLarge) },
            text = { Text("This removes this app's web cookies, cache and site storage. It does not sign you out of Chrome or your secure browser tab.") },
            confirmButton = {
                KhsDarkButton(
                    text = "Clear",
                    onClick = { engine.clearData(); clear = false; message = null; address = "" }
                )
            },
            dismissButton = {
                KhsOutlineButton(text = "Cancel", onClick = { clear = false })
            }
        )
    }
}
