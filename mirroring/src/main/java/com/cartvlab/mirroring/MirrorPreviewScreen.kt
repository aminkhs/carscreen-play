package com.cartvlab.mirroring

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.cartvlab.core.designsystem.*
import com.cartvlab.core.model.Settings

@Composable
fun MirrorPreviewScreen(controller: MediaProjectionController, settings: Settings) {
    val c = KhsTheme.colors
    val state by MirrorSessionManager.state.collectAsStateWithLifecycle()
    val bitmap by MirrorSessionManager.preview.collectAsStateWithLifecycle()
    var host by rememberSaveable { mutableStateOf("") }
    var token by rememberSaveable { mutableStateOf("") }
    var denied by remember { mutableStateOf(false) }
    val context = LocalContext.current
    var networkDenied by remember { mutableStateOf(false) }
    var pending by remember { mutableStateOf(false) }

    val consent = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
        pending = false
        if (result.resultCode == Activity.RESULT_OK && result.data != null) {
            denied = false
            runCatching {
                controller.start(
                    result.resultCode,
                    result.data!!,
                    CaptureOptions(settings.mirrorHeight, settings.mirrorFps, settings.hardware, host.trim(), token)
                )
            }.onFailure { denied = true }
        } else denied = true
    }
    val notify = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) {
        consent.launch(controller.consentIntent())
    }
    val network = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) { networkDenied = false; notify.launch(Manifest.permission.POST_NOTIFICATIONS) }
        else { pending = false; networkDenied = true }
    }

    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        Text("Screen mirroring", style = MaterialTheme.typography.headlineMedium)

        // KHS Dark live-telemetry card
        KhsCard(tone = KhsCardTone.DARK, shape = RoundedCornerShape(KhsRadius.Card)) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                KhsBadge(
                    text = if (state.active) "LIVE CAPTURE" else "STOPPED",
                    containerColor = if (state.active) c.lime else Color.White.copy(alpha = 0.14f),
                    contentColor = if (state.active) c.limeInk else Color.White
                )
                Text(
                    "${settings.mirrorHeight}p · ${settings.mirrorFps} fps target",
                    style = MaterialTheme.typography.labelMedium,
                    color = c.darkCardMuted
                )
            }
            if (state.active) {
                Text(
                    "${state.width} × ${state.height} · %.1f fps".format(state.fps),
                    style = MaterialTheme.typography.headlineSmall.copy(fontWeight = FontWeight.ExtraBold),
                    color = c.lime
                )
                Text(
                    "${state.frames} frames · ${state.transport}" + if (state.bitrate > 0) " · ${state.bitrate / 1000} kbps" else "",
                    style = MaterialTheme.typography.bodySmall,
                    color = c.darkCardMuted
                )
                if (state.encoder.isNotBlank()) {
                    Text(state.encoder, style = MaterialTheme.typography.labelSmall, color = c.darkCardMuted)
                }
            } else {
                Text(
                    "Capture your phone screen for a local preview or stream over private LAN to the experimental Lab Receiver app.",
                    style = MaterialTheme.typography.bodyMedium,
                    color = c.darkCardMuted
                )
            }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                KhsPrimaryButton(
                    text = "Start capture",
                    enabled = !state.active && !pending && (host.isBlank() || token.length == 8),
                    onClick = {
                        pending = true
                        if (host.isNotBlank() && Build.VERSION.SDK_INT >= 37 && context.checkSelfPermission(Manifest.permission.ACCESS_LOCAL_NETWORK) != PackageManager.PERMISSION_GRANTED)
                            network.launch(Manifest.permission.ACCESS_LOCAL_NETWORK)
                        else if (Build.VERSION.SDK_INT >= 33) notify.launch(Manifest.permission.POST_NOTIFICATIONS)
                        else consent.launch(controller.consentIntent())
                    },
                    modifier = Modifier.weight(1f)
                )
                KhsOutlineButton(
                    text = "Stop",
                    enabled = state.active,
                    onClick = { controller.stop() },
                    borderColor = Color.White.copy(alpha = 0.35f),
                    contentColor = Color.White
                )
            }
        }

        bitmap?.let {
            Image(
                bitmap = it.asImageBitmap(),
                contentDescription = "Live screen capture preview",
                modifier = Modifier
                    .fillMaxWidth()
                    .heightIn(max = 380.dp)
                    .clip(RoundedCornerShape(KhsRadius.Card))
            )
        }
        if (state.active && host.isNotBlank()) {
            KhsStatusBanner("Streaming to receiver. Local preview is disabled while the encoder owns the capture surface.", KhsCardTone.SKY)
        }
        state.error?.let { KhsStatusBanner(it, KhsCardTone.ERROR) }
        if (networkDenied) KhsStatusBanner("Local-network permission is required for the selected receiver. Grant it and retry.", KhsCardTone.ERROR)
        if (denied) KhsStatusBanner("Capture consent was cancelled or capture could not start. No new session is running.", KhsCardTone.ERROR)

        // Optional Lab Receiver card
        KhsCard(tone = KhsCardTone.NEUTRAL) {
            Text("Optional Lab Receiver", style = MaterialTheme.typography.titleLarge)
            Text(
                "Install the separate receiver APK on another Android device, keep its screen open, and enter its private LAN IP and 8-digit pairing code. Leave blank for local preview.",
                style = MaterialTheme.typography.bodySmall,
                color = c.muted
            )
            KhsTextField(
                value = host,
                onValueChange = { host = it },
                enabled = !state.active,
                label = "Receiver IP · blank = local preview",
                placeholder = "192.168.1.50"
            )
            KhsTextField(
                value = token,
                onValueChange = { token = it.filter(Char::isDigit).take(8) },
                enabled = !state.active,
                label = "8-digit receiver code",
                placeholder = "12345678"
            )
        }

        InfoCard(
            title = "Independent capture",
            body = "For local preview, select another app in the system consent picker to avoid recursive mirroring. Android Auto does not expose a generic mirroring receiver.",
            tone = KhsCardTone.SKY
        )
        InfoCard(
            title = "Protected content",
            body = "DRM video and FLAG_SECURE windows may appear black. Android does not reliably report the cause of black frames.",
            tone = KhsCardTone.BUTTER
        )
        Spacer(Modifier.height(12.dp))
    }
}
