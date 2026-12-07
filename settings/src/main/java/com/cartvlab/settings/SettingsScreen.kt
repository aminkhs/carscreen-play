package com.cartvlab.settings

import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.cartvlab.core.designsystem.*
import com.cartvlab.core.model.Settings

@Composable
fun SettingsScreen(
    value: Settings,
    save: (Settings) -> Unit,
    reset: () -> Unit,
    diagnostics: () -> Unit
) {
    val c = KhsTheme.colors
    var car by remember(value.car) { mutableStateOf(value.car) }
    var source by remember(value.testSource) { mutableStateOf(value.testSource) }
    var savedBanner by remember { mutableStateOf(false) }

    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        Text("Settings", style = MaterialTheme.typography.headlineMedium)

        // Appearance card
        KhsCard(tone = KhsCardTone.NEUTRAL) {
            Text("Appearance", style = MaterialTheme.typography.titleLarge)
            Text("KHS / Binusha palette in calm off-white Light or high-contrast charcoal Dark.", style = MaterialTheme.typography.bodySmall, color = c.muted)
            ChoiceRow("Theme", listOf("Light", "Dark", "System"), value.theme) { save(value.copy(theme = it)) }
        }

        // Playback & Subtitles card
        KhsCard(tone = KhsCardTone.NEUTRAL) {
            Text("Playback & Subtitles", style = MaterialTheme.typography.titleLarge)
            ChoiceRow("Playback quality ceiling", listOf("480", "720", "1080", "2160"), value.quality.toString(), suffix = "p") {
                save(value.copy(quality = it.toInt()))
            }
            ChoiceRow("Subtitle language", listOf("fa", "en", "ar"), value.subtitleLanguage) {
                save(value.copy(subtitleLanguage = it))
            }
            ChoiceRow("Subtitle encoding", listOf("UTF-8", "windows-1256"), value.subtitleEncoding) {
                save(value.copy(subtitleEncoding = it))
            }
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Text("Subtitle size", style = MaterialTheme.typography.titleSmall)
                KhsBadge("${(value.subtitleSize * 100).toInt()}%")
            }
            Slider(
                value = value.subtitleSize,
                onValueChange = { save(value.copy(subtitleSize = it)) },
                valueRange = 0.7f..1.6f
            )
        }

        // Mirroring & Encoder card
        KhsCard(tone = KhsCardTone.NEUTRAL) {
            Text("Mirroring & Encoder", style = MaterialTheme.typography.titleLarge)
            ChoiceRow("Mirroring short edge", listOf("360", "480", "720", "1080"), value.mirrorHeight.toString(), suffix = "p") {
                save(value.copy(mirrorHeight = it.toInt()))
            }
            ChoiceRow("Mirroring target FPS", listOf("10", "15", "24", "30"), value.mirrorFps.toString(), suffix = " fps") {
                save(value.copy(mirrorFps = it.toInt()))
            }
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Column(Modifier.weight(1f)) {
                    Text("Prefer hardware capture encoder", style = MaterialTheme.typography.titleSmall)
                    Text("Applies to the next receiver session.", style = MaterialTheme.typography.bodySmall, color = c.muted)
                }
                Switch(value.hardware, { save(value.copy(hardware = it)) })
            }
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Column(Modifier.weight(1f)) {
                    Text("Structured debug events", style = MaterialTheme.typography.titleSmall)
                    Text("Include lifecycle and settings events in diagnostics.", style = MaterialTheme.typography.bodySmall, color = c.muted)
                }
                Switch(value.debug, { save(value.copy(debug = it)) })
            }
        }

        // Vehicle & Test Source card
        KhsCard(tone = KhsCardTone.NEUTRAL) {
            Text("Vehicle & Test Source", style = MaterialTheme.typography.titleLarge)
            KhsTextField(value = car, onValueChange = { car = it.take(100); savedBanner = false }, label = "Vehicle model (user provided)")
            KhsTextField(value = source, onValueChange = { source = it; savedBanner = false }, label = "Configurable test video URL")
            KhsPrimaryButton(
                text = "Save vehicle and source",
                onClick = { save(value.copy(car = car, testSource = source)); savedBanner = true },
                modifier = Modifier.fillMaxWidth()
            )
            if (savedBanner) KhsStatusBanner("Saved vehicle model and test source.", KhsCardTone.SUCCESS)
        }

        // Diagnostics & Reset card
        KhsCard(tone = KhsCardTone.ALT) {
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                KhsDarkButton(text = "Export diagnostic report", onClick = diagnostics, modifier = Modifier.weight(1f))
                KhsOutlineButton(text = "Reset", onClick = reset)
            }
            Text(
                "HTTP sources are supported and unencrypted. Use HTTPS where available. No personal filenames, stream URLs, pairing codes or captured frames are exported.",
                style = MaterialTheme.typography.bodySmall,
                color = c.muted
            )
        }
        Spacer(Modifier.height(12.dp))
    }
}

@Composable
private fun ChoiceRow(
    label: String,
    options: List<String>,
    selected: String,
    suffix: String = "",
    onSelect: (String) -> Unit
) {
    Text(label, style = MaterialTheme.typography.titleSmall)
    Row(
        Modifier.horizontalScroll(rememberScrollState()),
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        options.forEach { opt ->
            KhsChoiceChip(
                label = "$opt$suffix",
                selected = selected == opt,
                onClick = { onSelect(opt) }
            )
        }
    }
}
