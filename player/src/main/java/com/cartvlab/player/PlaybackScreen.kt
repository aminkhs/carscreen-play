@file:androidx.annotation.OptIn(androidx.media3.common.util.UnstableApi::class)
package com.cartvlab.player

import android.Manifest
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.media3.common.*
import androidx.media3.ui.*
import com.cartvlab.core.designsystem.*
import com.cartvlab.core.model.Settings

@Composable
fun PlaybackScreen(
    repository: PlayerRepository,
    settings: Settings,
    fullscreen: Boolean,
    onFullscreen: (Boolean) -> Unit,
    open: (List<Uri>) -> Unit,
    url: (String) -> Unit,
    playlist: (Uri) -> Unit,
    subtitle: (Uri) -> Unit
) {
    val context = LocalContext.current
    val c = KhsTheme.colors
    val state by repository.state.collectAsStateWithLifecycle()
    var lanMessage by remember { mutableStateOf<String?>(null) }
    val networkPermission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        lanMessage = if (granted) "Local-network streams allowed." else "Local-network access denied; public internet streams remain available."
    }
    var input by rememberSaveable { mutableStateOf("") }
    var aspect by rememberSaveable { mutableIntStateOf(AspectRatioFrameLayout.RESIZE_MODE_FIT) }
    var showTracks by remember { mutableStateOf(false) }

    fun keep(uri: Uri) {
        runCatching { context.contentResolver.takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION) }
    }
    val files = rememberLauncherForActivityResult(ActivityResultContracts.OpenMultipleDocuments()) { uris ->
        if (uris.isNotEmpty()) { uris.forEach { keep(it) }; open(uris) }
    }
    val m3u = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { it?.let { uri -> keep(uri); playlist(uri) } }
    val subs = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { it?.let { uri -> subtitle(uri) } }

    val aspectLabel = when (aspect) {
        AspectRatioFrameLayout.RESIZE_MODE_ZOOM -> "Crop"
        AspectRatioFrameLayout.RESIZE_MODE_FILL -> "Stretch"
        else -> "Fit"
    }

    Column(
        Modifier
            .fillMaxSize()
            .then(if (!fullscreen) Modifier.verticalScroll(rememberScrollState()) else Modifier)
    ) {
        // Video surface in crisp KHS rounded frame (edge-to-edge in fullscreen)
        Box(
            modifier = if (fullscreen) {
                Modifier.fillMaxWidth().weight(1f).background(Color.Black)
            } else {
                Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp, vertical = 8.dp)
                    .clip(RoundedCornerShape(KhsRadius.Card))
                    .background(Color(0xFF161715))
                    .aspectRatio(16f / 9)
            }
        ) {
            AndroidView(
                factory = { PlayerView(it).apply { player = repository.player; keepScreenOn = true; useController = true } },
                update = {
                    it.player = repository.player
                    it.resizeMode = aspect
                    it.subtitleView?.setFractionalTextSize(0.0533f * settings.subtitleSize)
                },
                onRelease = { it.player = null },
                modifier = Modifier.fillMaxSize()
            )
        }

        // Sleek KHS pill player controls strip
        Row(
            Modifier
                .fillMaxWidth()
                .padding(horizontal = 20.dp, vertical = 6.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            KhsChoiceChip(
                label = if (fullscreen) "Exit fullscreen" else "Fullscreen",
                selected = fullscreen,
                onClick = { onFullscreen(!fullscreen) }
            )
            KhsChoiceChip(
                label = "+15s",
                selected = true,
                onClick = {
                    val p = repository.player
                    val next = (p.currentPosition + 15_000L).let { target ->
                        if (p.duration > 0) target.coerceAtMost(p.duration) else target
                    }
                    p.seekTo(next)
                }
            )
            KhsChoiceChip(
                label = "Mode: $aspectLabel",
                selected = aspect != AspectRatioFrameLayout.RESIZE_MODE_FIT,
                onClick = {
                    aspect = when (aspect) {
                        AspectRatioFrameLayout.RESIZE_MODE_FIT -> AspectRatioFrameLayout.RESIZE_MODE_ZOOM
                        AspectRatioFrameLayout.RESIZE_MODE_ZOOM -> AspectRatioFrameLayout.RESIZE_MODE_FILL
                        else -> AspectRatioFrameLayout.RESIZE_MODE_FIT
                    }
                }
            )
            KhsChoiceChip(label = "Audio", selected = showTracks, onClick = { showTracks = true })
        }

        state.error?.let { error ->
            Box(Modifier.padding(horizontal = 20.dp, vertical = 6.dp)) {
                KhsStatusBanner(
                    text = error,
                    tone = KhsCardTone.ERROR,
                    actionLabel = "Retry",
                    onAction = {
                        if (repository.player.playbackState == Player.STATE_ENDED) repository.player.seekTo(0)
                        repository.player.prepare()
                        repository.player.play()
                    }
                )
            }
        }

        if (!fullscreen) {
            Column(
                Modifier.padding(horizontal = 20.dp, vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp)
            ) {
                // Source launcher card
                KhsCard(tone = KhsCardTone.DARK) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                        KhsBadge("PHONE PLAYER · MEDIA3", containerColor = c.lime, contentColor = c.limeInk)
                        KhsBadge("MP4 · MKV · HLS", containerColor = Color.White.copy(alpha = 0.12f), contentColor = Color.White)
                    }
                    Text("Local files & playlists", style = MaterialTheme.typography.titleLarge)
                    Text(
                        "Files opened here are saved to the App playlist so you can play them directly from Android Auto.",
                        style = MaterialTheme.typography.bodySmall,
                        color = c.darkCardMuted
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                        KhsPrimaryButton(
                            text = "Open videos",
                            onClick = { files.launch(arrayOf("video/*", "application/octet-stream")) },
                            icon = KhsIcons.Play,
                            modifier = Modifier.weight(1f)
                        )
                        KhsOutlineButton(
                            text = "Import M3U",
                            onClick = { m3u.launch(arrayOf("*/*")) },
                            borderColor = Color.White.copy(alpha = 0.3f),
                            contentColor = Color.White,
                            modifier = Modifier.weight(1f)
                        )
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                        KhsOutlineButton(
                            text = "Bundled test",
                            onClick = { open(listOf(Uri.parse("asset:///test-pattern.mp4"))) },
                            borderColor = c.lime.copy(alpha = 0.6f),
                            contentColor = c.lime,
                            modifier = Modifier.weight(1f)
                        )
                        KhsOutlineButton(
                            text = "Add SRT / WebVTT",
                            onClick = { subs.launch(arrayOf("*/*")) },
                            borderColor = Color.White.copy(alpha = 0.3f),
                            contentColor = Color.White,
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                // Network stream card
                KhsCard(tone = KhsCardTone.NEUTRAL) {
                    Text("Stream URL", style = MaterialTheme.typography.titleMedium)
                    KhsTextField(
                        value = input,
                        onValueChange = { input = it },
                        label = "HTTP / HTTPS video or HLS URL",
                        placeholder = "https://example.com/stream.m3u8"
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                        KhsPrimaryButton(
                            text = "Play URL",
                            onClick = { url(input) },
                            enabled = input.isNotBlank(),
                            modifier = Modifier.weight(1f)
                        )
                        KhsOutlineButton(
                            text = "Test URL",
                            onClick = { url(settings.testSource) },
                            modifier = Modifier.weight(1f)
                        )
                    }
                    if (Build.VERSION.SDK_INT >= 37) {
                        KhsOutlineButton(
                            text = "Allow local-network streams",
                            onClick = { networkPermission.launch(Manifest.permission.ACCESS_LOCAL_NETWORK) },
                            modifier = Modifier.fillMaxWidth()
                        )
                    }
                    lanMessage?.let { KhsStatusBanner(text = it, tone = KhsCardTone.SKY) }
                }

                // Subtitle note
                KhsCard(tone = KhsCardTone.MINT, padding = PaddingValues(16.dp)) {
                    Text(
                        "Subtitles: ${settings.subtitleEncoding} · Language: ${settings.subtitleLanguage.uppercase()} · Size: ${(settings.subtitleSize * 100).toInt()}%",
                        style = MaterialTheme.typography.labelLarge
                    )
                    Text(
                        "Persian UTF-8 and Windows-1256 subtitles are supported and configurable in Settings.",
                        style = MaterialTheme.typography.bodySmall
                    )
                }

                // Playlist card with active highlight
                KhsCard(tone = KhsCardTone.NEUTRAL) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                        Text("Playlist", style = MaterialTheme.typography.titleLarge)
                        KhsBadge("${state.entries.size} items")
                    }
                    if (state.entries.isEmpty()) {
                        Text(
                            "No videos queued yet. Open videos from your phone, import an M3U playlist, or try the Bundled test.",
                            style = MaterialTheme.typography.bodyMedium,
                            color = c.muted
                        )
                    } else {
                        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            state.entries.forEachIndexed { i, entry ->
                                val active = i == state.currentIndex
                                Surface(
                                    onClick = {
                                        repository.player.seekToDefaultPosition(i)
                                        repository.player.play()
                                    },
                                    shape = RoundedCornerShape(KhsRadius.Md),
                                    color = if (active) c.lime else c.surfaceAlt.copy(alpha = 0.55f),
                                    contentColor = if (active) c.limeInk else c.ink,
                                    border = if (active) null else BorderStroke(1.dp, c.border),
                                    modifier = Modifier.fillMaxWidth()
                                ) {
                                    Row(
                                        Modifier.padding(horizontal = 14.dp, vertical = 12.dp),
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(10.dp)
                                    ) {
                                        Surface(
                                            shape = CircleShape,
                                            color = if (active) Color(0xFF161715) else c.surface,
                                            contentColor = if (active) c.lime else c.muted,
                                            modifier = Modifier.size(28.dp)
                                        ) {
                                            Box(contentAlignment = Alignment.Center) {
                                                Text("${i + 1}", style = MaterialTheme.typography.labelSmall)
                                            }
                                        }
                                        Text(
                                            text = entry.title,
                                            style = MaterialTheme.typography.titleSmall,
                                            maxLines = 1,
                                            overflow = TextOverflow.Ellipsis,
                                            modifier = Modifier.weight(1f)
                                        )
                                        if (active) {
                                            KhsBadge(
                                                text = if (state.isPlaying) "PLAYING" else "PAUSED",
                                                containerColor = Color(0xFF161715),
                                                contentColor = Color.White
                                            )
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                Spacer(Modifier.height(12.dp))
            }
        }
    }

    if (showTracks) {
        AlertDialog(
            onDismissRequest = { showTracks = false },
            shape = RoundedCornerShape(KhsRadius.Card),
            title = { Text("Audio tracks", style = MaterialTheme.typography.titleLarge) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    KhsChoiceChip(
                        label = "Automatic",
                        selected = repository.player.trackSelectionParameters.overrides.isEmpty(),
                        onClick = {
                            repository.player.trackSelectionParameters = repository.player.trackSelectionParameters
                                .buildUpon().clearOverridesOfType(C.TRACK_TYPE_AUDIO).build()
                            showTracks = false
                        }
                    )
                    repository.player.currentTracks.groups.filter { it.type == C.TRACK_TYPE_AUDIO }.forEach { group ->
                        for (i in 0 until group.length) {
                            val format = group.getTrackFormat(i)
                            TextButton(
                                enabled = group.isTrackSupported(i),
                                onClick = {
                                    repository.player.trackSelectionParameters = repository.player.trackSelectionParameters
                                        .buildUpon().setOverrideForType(TrackSelectionOverride(group.mediaTrackGroup, i)).build()
                                    showTracks = false
                                }
                            ) {
                                Text("${format.label ?: format.language ?: "Audio"} · ${format.channelCount} ch")
                            }
                        }
                    }
                }
            },
            confirmButton = {
                KhsOutlineButton(text = "Close", onClick = { showTracks = false })
            }
        )
    }
}
