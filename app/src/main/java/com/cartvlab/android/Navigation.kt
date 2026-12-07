package com.cartvlab.android

import android.app.Activity
import android.content.Intent
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.cartvlab.core.designsystem.*
import com.cartvlab.diagnostics.DiagnosticsScreen
import com.cartvlab.mirroring.MirrorPreviewScreen
import com.cartvlab.mirroring.MirrorSessionManager
import com.cartvlab.player.PlaybackScreen
import com.cartvlab.settings.SettingsScreen
import kotlinx.coroutines.launch

private data class NavTab(val route: String, val label: String, val icon: ImageVector)

@Composable
fun Navigation(model: LabViewModel, initial: String) {
    var screen by rememberSaveable { mutableStateOf(initial) }
    var fullscreen by rememberSaveable { mutableStateOf(false) }
    var installTick by remember { mutableIntStateOf(0) }
    val context = LocalContext.current
    val settings by model.settings.collectAsStateWithLifecycle()
    val facts by model.facts.collectAsStateWithLifecycle()
    val capabilities by model.capabilities.collectAsStateWithLifecycle()
    val results by model.journal.results.collectAsStateWithLifecycle()
    val message by model.message.collectAsStateWithLifecycle()
    val playerState by model.player.state.collectAsStateWithLifecycle()
    val mirrorState by MirrorSessionManager.state.collectAsStateWithLifecycle()
    val activity = context as Activity
    val dark = settings.theme == "Dark" || (settings.theme == "System" && isSystemInDarkTheme())
    val c = KhsTheme.colors

    LifecycleEventEffect(Lifecycle.Event.ON_RESUME) { installTick++ }
    val source = remember(installTick) { installSource(context) }

    DisposableEffect(fullscreen, dark) {
        val controller = WindowCompat.getInsetsController(activity.window, activity.window.decorView)
        controller.isAppearanceLightStatusBars = !dark
        controller.isAppearanceLightNavigationBars = !dark
        activity.window.isNavigationBarContrastEnforced = false
        if (fullscreen) controller.hide(WindowInsetsCompat.Type.systemBars()) else controller.show(WindowInsetsCompat.Type.systemBars())
        onDispose { controller.show(WindowInsetsCompat.Type.systemBars()) }
    }
    fun go(destination: String) {
        if (screen == "Watch Videos" && destination != screen) { model.player.pause() }
        screen = destination
    }
    BackHandler(screen != "Home" || fullscreen) { if (fullscreen) fullscreen = false else go("Home") }
    val patternLauncher = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        if (result.resultCode == Activity.RESULT_OK) go("Watch Videos")
    }
    fun pattern() { patternLauncher.launch(Intent(context, TestDisplayActivity::class.java)) }
    fun openBrowser() { context.startActivity(Intent(context, com.cartvlab.browser.BrowserActivity::class.java)) }
    val scope = rememberCoroutineScope()
    LaunchedEffect(screen) { if (screen == "Diagnostics" || screen == "Vehicle Connection Status") model.refresh() }

    val primaryTabs = remember {
        listOf(
            NavTab("Home", "Home", KhsIcons.Home),
            NavTab("Android Auto Setup", "Car", KhsIcons.Car),
            NavTab("Watch Videos", "Videos", KhsIcons.Play),
            NavTab("Settings", "Settings", KhsIcons.Settings)
        )
    }

    Scaffold(
        containerColor = c.canvas,
        topBar = {
            if (!fullscreen) KhsTopBar(
                appName = stringResource(R.string.app_name),
                showBack = screen != "Home" && primaryTabs.none { it.route == screen },
                onBack = { go("Home") },
                onScreenshot = {
                    scope.launch {
                        val uri = com.cartvlab.core.common.Screenshots.captureAndSave(context, activity.window, "CarScreenPlay")
                        android.widget.Toast.makeText(
                            context,
                            if (uri != null) "Screenshot saved to gallery (Pictures/CarScreen Play)" else "Screenshot failed",
                            android.widget.Toast.LENGTH_SHORT
                        ).show()
                    }
                }
            )
        },
        bottomBar = {
            if (!fullscreen) KhsBottomNav(
                tabs = primaryTabs,
                currentRoute = screen,
                onSelect = ::go
            )
        }
    ) { padding ->
        Box(
            Modifier
                .fillMaxSize()
                .padding(padding)
                .background(c.canvas)
        ) {
            when (screen) {
                "Home" -> Dashboard(
                    playInstalled = source.looksLikePlay,
                    playlistCount = playerState.entries.size,
                    mirrorActive = mirrorState.active,
                    observationCount = results.size,
                    open = { dest ->
                        when (dest) {
                            "Test Display" -> pattern()
                            "YouTube & Browser" -> openBrowser()
                            else -> go(dest)
                        }
                    }
                )
                "Watch Videos" -> PlaybackScreen(
                    model.player, settings, fullscreen, { fullscreen = it },
                    model::open, model::url, model::playlist, model::subtitle
                )
                "Screen Mirroring" -> MirrorPreviewScreen(model.projection, settings)
                "Diagnostics", "Vehicle Connection Status" -> DiagnosticsScreen(
                    facts, capabilities, results.size, model::refresh, model::export, model::record, message
                )
                "Android Auto Setup" -> CarSetupScreen(::openBrowser)
                "Settings" -> SettingsScreen(settings, model::save, model::reset) { go("Diagnostics") }
            }
        }
    }
}

@Composable
private fun KhsTopBar(
    appName: String,
    showBack: Boolean,
    onBack: () -> Unit,
    onScreenshot: () -> Unit
) {
    val c = KhsTheme.colors
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .statusBarsPadding()
            .padding(horizontal = 20.dp, vertical = 14.dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            if (showBack) {
                Surface(
                    onClick = onBack,
                    shape = CircleShape,
                    color = c.surface,
                    contentColor = c.ink,
                    border = BorderStroke(1.dp, c.border),
                    modifier = Modifier.size(42.dp)
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(KhsIcons.Back, contentDescription = "Back", modifier = Modifier.size(20.dp))
                    }
                }
            }
            // Signature KHS dark pill brand mark
            Surface(
                shape = RoundedCornerShape(14.dp),
                color = Color(0xFF161715),
                contentColor = c.lime
            ) {
                Text(
                    text = appName,
                    style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.ExtraBold),
                    modifier = Modifier.padding(horizontal = 14.dp, vertical = 8.dp)
                )
            }
            KhsBadge(text = "v${BuildConfig.VERSION_NAME}")
        }
        Surface(
            onClick = onScreenshot,
            shape = CircleShape,
            color = c.surface,
            contentColor = c.ink,
            border = BorderStroke(1.dp, c.border)
        ) {
            Row(
                Modifier.padding(horizontal = 14.dp, vertical = 9.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Icon(KhsIcons.Camera, contentDescription = "Screenshot", modifier = Modifier.size(16.dp))
                Text("Capture", style = MaterialTheme.typography.labelMedium)
            }
        }
    }
}

@Composable
private fun KhsBottomNav(
    tabs: List<NavTab>,
    currentRoute: String,
    onSelect: (String) -> Unit
) {
    val c = KhsTheme.colors
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .navigationBarsPadding()
            .padding(horizontal = 16.dp, vertical = 10.dp),
        contentAlignment = Alignment.Center
    ) {
        Surface(
            shape = RoundedCornerShape(KhsRadius.Card),
            color = c.surface,
            border = BorderStroke(1.dp, c.border),
            modifier = Modifier.fillMaxWidth()
        ) {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 8.dp, vertical = 8.dp),
                horizontalArrangement = Arrangement.SpaceEvenly,
                verticalAlignment = Alignment.CenterVertically
            ) {
                tabs.forEach { tab ->
                    val active = currentRoute == tab.route
                    Surface(
                        onClick = { onSelect(tab.route) },
                        shape = CircleShape,
                        color = if (active) c.lime else Color.Transparent,
                        contentColor = if (active) c.limeInk else c.muted,
                        modifier = Modifier.heightIn(min = 44.dp)
                    ) {
                        Row(
                            Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Icon(tab.icon, contentDescription = tab.label, modifier = Modifier.size(18.dp))
                            if (active) {
                                Text(tab.label, style = MaterialTheme.typography.labelMedium)
                            }
                        }
                    }
                }
            }
        }
    }
}

private data class DashboardTile(
    val number: String,
    val title: String,
    val displayTitle: String,
    val subtitle: String,
    val metric: String,
    val tone: KhsCardTone,
    val icon: ImageVector
)

@Composable
private fun Dashboard(
    playInstalled: Boolean,
    playlistCount: Int,
    mirrorActive: Boolean,
    observationCount: Int,
    open: (String) -> Unit
) {
    val c = KhsTheme.colors
    val tiles = remember(playInstalled, playlistCount, mirrorActive, observationCount) {
        listOf(
            DashboardTile(
                number = "01",
                title = "Android Auto Setup",
                displayTitle = "Android Auto Setup",
                subtitle = "Install check, car layout & live side card",
                metric = if (playInstalled) "READY" else "SETUP",
                tone = KhsCardTone.MINT,
                icon = KhsIcons.Car
            ),
            DashboardTile(
                number = "02",
                title = "Watch Videos",
                displayTitle = "Watch Videos",
                subtitle = "Local files, HLS streams & Persian subtitles",
                metric = if (playlistCount > 0) "$playlistCount" else "PLAY",
                tone = KhsCardTone.DARK,
                icon = KhsIcons.Play
            ),
            DashboardTile(
                number = "03",
                title = "YouTube & Browser",
                displayTitle = "YouTube & Browser",
                subtitle = "Web video & shared car Google sign-in",
                metric = "WEB",
                tone = KhsCardTone.BUTTER,
                icon = KhsIcons.Globe
            ),
            DashboardTile(
                number = "04",
                title = "Screen Mirroring",
                displayTitle = "Screen Mirroring",
                subtitle = "Consent-based capture & LAN lab receiver",
                metric = if (mirrorActive) "LIVE" else "IDLE",
                tone = KhsCardTone.SKY,
                icon = KhsIcons.Cast
            ),
            DashboardTile(
                number = "05",
                title = "Diagnostics",
                displayTitle = "Android Auto Diagnostics",
                subtitle = "Device facts, capabilities & test journal",
                metric = "$observationCount",
                tone = KhsCardTone.LILAC,
                icon = KhsIcons.Diagnostics
            ),
            DashboardTile(
                number = "06",
                title = "Test Display",
                displayTitle = "Test Display",
                subtitle = "Phone rendering & live frame counter",
                metric = "FPS",
                tone = KhsCardTone.NEUTRAL,
                icon = KhsIcons.Display
            ),
            DashboardTile(
                number = "07",
                title = "Settings",
                displayTitle = "Settings",
                subtitle = "Theme, playback ceiling, subtitles & export",
                metric = "PREF",
                tone = KhsCardTone.NEUTRAL,
                icon = KhsIcons.Settings
            )
        )
    }

    LazyVerticalGrid(
        columns = GridCells.Adaptive(164.dp),
        contentPadding = PaddingValues(horizontal = 20.dp, vertical = 8.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
        horizontalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        // KHS Signature Lime Feature Hero (40dp radius)
        item(span = { GridItemSpan(maxLineSpan) }) {
            KhsCard(
                tone = KhsCardTone.LIME,
                shape = RoundedCornerShape(KhsRadius.Feature),
                padding = PaddingValues(24.dp)
            ) {
                Row(
                    Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    KhsBadge(
                        text = if (BuildConfig.DRIVING_LOCK) "DRIVING LOCK · 30 KM/H" else "PERSONAL BUILD",
                        containerColor = Color(0xFF161715),
                        contentColor = Color.White
                    )
                    KhsBadge(
                        text = if (playInstalled) "PLAY SOURCE ✓" else "SIDELOADED",
                        containerColor = Color(0xFF161715).copy(alpha = 0.12f),
                        contentColor = Color(0xFF161715)
                    )
                }
                Spacer(Modifier.height(4.dp))
                Text(
                    text = "VIDEO & YOUTUBE\nON YOUR CAR SCREEN",
                    style = MaterialTheme.typography.displaySmall,
                    color = Color(0xFF161715)
                )
                Text(
                    text = "Phone Media3 player, shared YouTube browser, and live Android Auto car display with side card next to Maps.",
                    style = MaterialTheme.typography.bodyMedium,
                    color = Color(0xFF161715).copy(alpha = 0.82f)
                )
                Spacer(Modifier.height(4.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                    KhsDarkButton(
                        text = "Car Setup",
                        onClick = { open("Android Auto Setup") },
                        icon = KhsIcons.Car,
                        modifier = Modifier.weight(1f)
                    )
                    KhsOutlineButton(
                        text = "YouTube",
                        onClick = { open("YouTube & Browser") },
                        borderColor = Color(0xFF161715),
                        contentColor = Color(0xFF161715),
                        icon = KhsIcons.Globe,
                        modifier = Modifier.weight(1f)
                    )
                }
            }
        }

        item(span = { GridItemSpan(maxLineSpan) }) {
            Row(
                Modifier.fillMaxWidth().padding(top = 6.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                SectionTitle("Quick modules")
                Text("7 tools", style = MaterialTheme.typography.labelMedium, color = c.muted)
            }
        }

        items(tiles, key = { it.title }) { tile ->
            KhsClickableCard(
                onClick = { open(tile.title) },
                tone = tile.tone,
                modifier = Modifier.heightIn(min = 186.dp),
                padding = PaddingValues(18.dp)
            ) {
                Row(
                    Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Surface(
                        shape = CircleShape,
                        color = if (tile.tone == KhsCardTone.DARK) c.lime else LocalContentColor.current.copy(alpha = 0.10f),
                        contentColor = if (tile.tone == KhsCardTone.DARK) c.limeInk else LocalContentColor.current,
                        modifier = Modifier.size(38.dp)
                    ) {
                        Box(contentAlignment = Alignment.Center) {
                            Icon(tile.icon, contentDescription = null, modifier = Modifier.size(19.dp))
                        }
                    }
                    Text(
                        text = tile.number,
                        style = MaterialTheme.typography.labelMedium,
                        color = if (tile.tone == KhsCardTone.DARK) c.lime else LocalContentColor.current.copy(alpha = 0.65f)
                    )
                }
                Spacer(Modifier.weight(1f))
                Text(tile.displayTitle, style = MaterialTheme.typography.titleMedium)
                Text(
                    tile.subtitle,
                    style = MaterialTheme.typography.bodySmall,
                    color = LocalContentColor.current.copy(alpha = 0.76f)
                )
                Text(
                    text = tile.metric,
                    style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.ExtraBold),
                    color = if (tile.tone == KhsCardTone.DARK) c.lime else LocalContentColor.current
                )
            }
        }

        item(span = { GridItemSpan(maxLineSpan) }) { Spacer(Modifier.height(12.dp)) }
    }
}
