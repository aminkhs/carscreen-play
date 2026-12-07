package com.cartvlab.android

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.cartvlab.android.car.CarDisplay
import com.cartvlab.android.car.CarDisplayPrefs
import com.cartvlab.android.car.CarEntryPoint
import com.cartvlab.android.car.CarFit
import com.cartvlab.android.car.CarLayout
import com.cartvlab.android.car.SpeedGuard
import com.cartvlab.android.car.SpeedLockPolicy
import com.cartvlab.core.designsystem.*
import dagger.hilt.android.EntryPointAccessors
import kotlinx.coroutines.launch

private const val GEARHEAD = "com.google.android.projection.gearhead"
private const val PLAY_STORE = "com.android.vending"
private val SYSTEM_INSTALLERS = setOf("com.google.android.packageinstaller", "com.android.packageinstaller", PLAY_STORE)

/** How this APK was installed. Android Auto 17+ checks this before showing a Car App Library app. */
data class InstallSource(val installing: String?, val initiating: String?) {
    val looksLikePlay: Boolean get() = installing == PLAY_STORE && (initiating == null || initiating in SYSTEM_INSTALLERS)
}

fun installSource(context: Context): InstallSource = runCatching {
    val pm = context.packageManager
    if (Build.VERSION.SDK_INT >= 30) pm.getInstallSourceInfo(context.packageName).let { InstallSource(it.installingPackageName, it.initiatingPackageName) }
    else @Suppress("DEPRECATION") InstallSource(pm.getInstallerPackageName(context.packageName), null)
}.getOrDefault(InstallSource(null, null))

/** Live miniature car-screen layout preview inside CarDisplaySettings. */
@Composable
private fun CarScreenPreview(display: CarDisplay) {
    val c = KhsTheme.colors
    Surface(
        shape = RoundedCornerShape(KhsRadius.Md),
        color = Color(0xFF161715),
        border = BorderStroke(1.dp, c.border),
        modifier = Modifier.fillMaxWidth().height(92.dp)
    ) {
        Row(
            Modifier.fillMaxSize().padding(10.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            val videoWeight = if (display.layout == CarLayout.FULL) 1f else display.panelPercent / 100f
            val otherWeight = (1f - videoWeight).coerceAtLeast(0.15f)

            @Composable
            fun videoPane(weight: Float) {
                Box(
                    modifier = Modifier
                        .weight(weight)
                        .fillMaxHeight()
                        .clip(RoundedCornerShape(12.dp))
                        .background(c.lime),
                    contentAlignment = Alignment.Center
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text("VIDEO", style = MaterialTheme.typography.labelMedium.copy(fontWeight = FontWeight.ExtraBold), color = Color(0xFF161715))
                        Text(
                            if (display.layout == CarLayout.FULL) "100% · ${display.fit.label}" else "${display.panelPercent}% · ${display.fit.label}",
                            style = MaterialTheme.typography.labelSmall,
                            color = Color(0xFF161715).copy(alpha = 0.78f)
                        )
                    }
                }
            }

            @Composable
            fun otherPane(weight: Float) {
                Box(
                    modifier = Modifier
                        .weight(weight)
                        .fillMaxHeight()
                        .clip(RoundedCornerShape(12.dp))
                        .background(if (display.browserBeside) c.sky else Color(0xFF282B25)),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        if (display.browserBeside) "BROWSER" else "EMPTY",
                        style = MaterialTheme.typography.labelSmall,
                        color = if (display.browserBeside) c.skyInk else Color.White.copy(alpha = 0.65f)
                    )
                }
            }

            when (display.layout) {
                CarLayout.FULL -> videoPane(1f)
                CarLayout.LEFT -> { videoPane(videoWeight); otherPane(otherWeight) }
                CarLayout.RIGHT -> { otherPane(otherWeight); videoPane(videoWeight) }
            }
        }
    }
}

/** Car screen display settings, shared live with the running Android Auto session. */
@Composable
private fun CarDisplaySettings() {
    val context = LocalContext.current
    val c = KhsTheme.colors
    val store = remember { EntryPointAccessors.fromApplication(context.applicationContext, CarEntryPoint::class.java).store() }
    val display by CarDisplayPrefs.state.collectAsStateWithLifecycle()
    val scope = rememberCoroutineScope()
    LaunchedEffect(Unit) { CarDisplayPrefs.load(store) }
    fun update(change: (CarDisplay) -> CarDisplay) { scope.launch { CarDisplayPrefs.update(store, change) } }

    @Composable
    fun <T> choices(title: String, options: List<T>, selected: T, label: (T) -> String, pick: (T) -> Unit) {
        Text(title, style = MaterialTheme.typography.titleSmall)
        Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            options.forEach { option -> KhsChoiceChip(label = label(option), selected = option == selected, onClick = { pick(option) }) }
        }
    }

    @Composable
    fun switchRow(title: String, text: String, checked: Boolean, change: (Boolean) -> Unit) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(title, style = MaterialTheme.typography.titleSmall)
                Text(text, style = MaterialTheme.typography.bodySmall, color = c.muted)
            }
            Switch(checked = checked, onCheckedChange = change)
        }
    }

    KhsCard(tone = KhsCardTone.NEUTRAL) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Text("Car screen display", style = MaterialTheme.typography.titleLarge)
            KhsBadge("LIVE SYNC", containerColor = c.mint, contentColor = c.mintInk)
        }
        Text("Changes apply to your connected Android Auto session immediately.", style = MaterialTheme.typography.bodySmall, color = c.muted)
        CarScreenPreview(display)
        choices("Video position", CarLayout.entries, display.layout, { it.label }) { v -> update { it.copy(layout = v) } }
        if (display.layout != CarLayout.FULL) {
            choices("Video width", CarDisplay.PANEL_SIZES, display.panelPercent, { "$it%" }) { v -> update { it.copy(panelPercent = v) } }
        }
        choices("Side card next to Waze / Maps", CarDisplay.CARD_RATES, display.cardFps, { CarDisplay.cardLabel(it) }) { v -> update { it.copy(cardFps = v) } }
        Text(
            "Updates the Android Auto split-screen media cover with live video frames (1–4 fps) or keeps a still frame.",
            style = MaterialTheme.typography.bodySmall,
            color = c.muted
        )
        choices("Picture fit", CarFit.entries, display.fit, { it.label }) { v -> update { it.copy(fit = v) } }
        Text(display.fit.hint, style = MaterialTheme.typography.bodySmall, color = c.muted)
        if (display.layout != CarLayout.FULL) {
            switchRow("Browser on the other side", "Show a website (e.g. Google Maps) next to the video", display.browserBeside) { on ->
                update { it.copy(browserBeside = on) }
            }
        }
        switchRow("Hide top buttons", "Frees the right side of the car screen; tap the ‹ arrow to bring them back", display.buttonsHidden) { on ->
            update { it.copy(buttonsHidden = on) }
        }
        val limit = SpeedLockPolicy.LIMIT_KMH.toInt()
        HorizontalDivider(color = c.border)
        if (BuildConfig.DRIVING_LOCK) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Text("Driving lock", style = MaterialTheme.typography.titleSmall)
                KhsBadge("ALWAYS ON · $limit KM/H", containerColor = c.butter, contentColor = c.butterInk)
            }
            Text(
                "Above $limit km/h (measured with GPS + car speed sensor) the car screen shows only an audio icon while sound keeps playing.",
                style = MaterialTheme.typography.bodySmall,
                color = c.muted
            )
        } else {
            switchRow("Driving lock", "Audio only above $limit km/h (GPS). Off by default in this personal build.", display.safetyLock) { on ->
                update { it.copy(safetyLock = on) }
            }
        }
    }
}

@Composable
fun CarSetupScreen(openBrowser: () -> Unit) {
    val context = LocalContext.current
    val c = KhsTheme.colors
    val videoPermission = if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_VIDEO else Manifest.permission.READ_EXTERNAL_STORAGE
    fun granted(p: String) = ContextCompat.checkSelfPermission(context, p) == PackageManager.PERMISSION_GRANTED
    var refresh by remember { mutableIntStateOf(0) }
    LifecycleEventEffect(Lifecycle.Event.ON_RESUME) { refresh++ }
    val request = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { refresh++ }
    val autoVersion = remember(refresh) { runCatching { context.packageManager.getPackageInfo(GEARHEAD, 0).versionName }.getOrNull() }
    val source = remember(refresh) { installSource(context) }
    val appName = remember { context.applicationInfo.loadLabel(context.packageManager).toString() }
    fun open(url: String) = runCatching { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }

    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text("Android Auto setup", style = MaterialTheme.typography.headlineMedium)
            Text(
                if (autoVersion != null) "Android Auto $autoVersion detected on this phone." else "Android Auto app was not found on this phone.",
                style = MaterialTheme.typography.bodyMedium,
                color = c.muted
            )
        }

        // Install source check hero card
        val ok = source.looksLikePlay
        KhsCard(tone = if (ok) KhsCardTone.SUCCESS else KhsCardTone.ERROR, shape = RoundedCornerShape(KhsRadius.Card)) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                KhsBadge(
                    text = if (ok) "PLAY SOURCE VERIFIED" else "ACTION REQUIRED",
                    containerColor = if (ok) c.success else c.error,
                    contentColor = Color.White
                )
                IconButton(onClick = { refresh++ }) {
                    Icon(KhsIcons.Refresh, contentDescription = "Check again", modifier = Modifier.size(18.dp))
                }
            }
            Text(
                if (ok) "Installed as a Google Play app" else "Android Auto will hide the video screen",
                style = MaterialTheme.typography.titleLarge
            )
            Text(
                "Installer: ${source.installing ?: "unknown (sideloaded)"}\nStarted by: ${source.initiating ?: "unknown"}",
                style = MaterialTheme.typography.bodySmall
            )
            Text(
                if (ok) "Android Auto accepts apps recorded as installed by Google Play. Enable Unknown sources too, then reconnect to the car."
                else "The media card next to Maps works with Unknown sources, but Android Auto 17+ hides sideloaded Car App Library video screens. Reinstall this APK with KingInstaller + Shizuku below.",
                style = MaterialTheme.typography.bodyMedium
            )
        }

        // Permissions card with individual live status badges
        key(refresh) {
            val hasVideo = granted(videoPermission)
            val hasLoc = granted(Manifest.permission.ACCESS_FINE_LOCATION)
            val hasCarSpeed = granted(SpeedGuard.CAR_SPEED)
            val needed = listOf(videoPermission, Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION, SpeedGuard.CAR_SPEED).filterNot(::granted)
            KhsCard(tone = KhsCardTone.NEUTRAL) {
                Text("Permissions", style = MaterialTheme.typography.titleMedium)
                Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    PermissionPill("Video library", hasVideo)
                    PermissionPill("GPS location", hasLoc)
                    PermissionPill("Car speed", hasCarSpeed)
                }
                KhsPrimaryButton(
                    text = if (needed.isEmpty()) "All permissions granted ✓" else "Allow video library, location & car speed",
                    onClick = { request.launch(needed.toTypedArray()) },
                    enabled = needed.isNotEmpty(),
                    modifier = Modifier.fillMaxWidth()
                )
            }
        }

        // Car display live settings card
        CarDisplaySettings()

        SectionTitle("Setup steps")

        KhsCard(tone = KhsCardTone.MINT) {
            KhsBadge("STEP 01", containerColor = c.mintInk, contentColor = Color.White)
            Text("Install Shizuku", style = MaterialTheme.typography.titleMedium)
            Text(
                "Install Shizuku from Google Play and start it with Wireless debugging (no root needed).",
                style = MaterialTheme.typography.bodyMedium
            )
            KhsDarkButton(
                text = "Shizuku on Google Play",
                onClick = { open("https://play.google.com/store/apps/details?id=moe.shizuku.privileged.api") },
                modifier = Modifier.fillMaxWidth()
            )
        }

        KhsCard(tone = KhsCardTone.BUTTER) {
            KhsBadge("STEP 02", containerColor = c.butterInk, contentColor = Color.White)
            Text("Reinstall with KingInstaller", style = MaterialTheme.typography.titleMedium)
            Text(
                "Download KingInstaller from GitHub, allow Shizuku, pick this APK, and install via Shizuku. Your data is kept; repeat on updates until the top card turns green.",
                style = MaterialTheme.typography.bodyMedium
            )
            KhsDarkButton(
                text = "KingInstaller on GitHub",
                onClick = { open("https://github.com/fcaronte/KingInstaller/releases") },
                modifier = Modifier.fillMaxWidth()
            )
        }

        KhsCard(tone = KhsCardTone.SKY) {
            KhsBadge("STEP 03", containerColor = c.skyInk, contentColor = Color.White)
            Text("Android Auto developer settings", style = MaterialTheme.typography.titleMedium)
            Text(
                "In Android Auto settings tap Version 10 times → ⋮ → Developer settings → enable Unknown sources. Then Force stop Android Auto, Clear cache, and tick \"$appName\" in Customize launcher.",
                style = MaterialTheme.typography.bodyMedium
            )
            KhsDarkButton(
                text = "Android Auto app info (force stop / cache)",
                onClick = {
                    runCatching {
                        context.startActivity(
                            Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$GEARHEAD"))
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                    }
                },
                modifier = Modifier.fillMaxWidth()
            )
        }

        KhsCard(tone = KhsCardTone.DARK) {
            KhsBadge("STEP 04", containerColor = c.lime, contentColor = c.limeInk)
            Text("Sign in to YouTube on the phone", style = MaterialTheme.typography.titleMedium)
            Text(
                "Sign in once inside this app's browser. The car-screen browser shares the exact same session cookies.",
                style = MaterialTheme.typography.bodyMedium,
                color = c.darkCardMuted
            )
            KhsPrimaryButton(
                text = "Open browser & sign in",
                onClick = openBrowser,
                icon = KhsIcons.Globe,
                modifier = Modifier.fillMaxWidth()
            )
        }

        InfoCard(
            title = "Next to Waze / Google Maps (split screen)",
            body = "Start a video, then switch to your navigation app. Android Auto's side card keeps the audio playing and updates its cover with live video frames (1–4 fps) or a still image, plus play/pause/next controls.",
            tone = KhsCardTone.LILAC,
            badge = "LIVE SIDE CARD"
        )
        InfoCard(
            title = "Using it in the car",
            body = "Open $appName from the car launcher → Menu → Phone videos, YouTube, or Browser. Tap the screen to interact, tap pan (✥) to scroll, and tap the › arrow to hide buttons.",
            tone = KhsCardTone.NEUTRAL
        )
        InfoCard(
            title = "Safety",
            body = if (BuildConfig.DRIVING_LOCK) "Above 30 km/h the video and live side card switch to audio-only. Watch only while parked."
            else "This personal build has no driving lock unless you enable it above. Never watch video while driving.",
            tone = KhsCardTone.ALT
        )
        Spacer(Modifier.height(12.dp))
    }
}

@Composable
private fun PermissionPill(name: String, granted: Boolean) {
    val c = KhsTheme.colors
    KhsBadge(
        text = if (granted) "$name ✓" else "$name · needed",
        containerColor = if (granted) c.successBg else c.warningBg,
        contentColor = if (granted) (if (c.isDark) c.success else c.mintInk) else (if (c.isDark) c.warning else c.butterInk)
    )
}
