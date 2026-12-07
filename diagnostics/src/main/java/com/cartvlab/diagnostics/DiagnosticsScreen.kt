package com.cartvlab.diagnostics

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import com.cartvlab.core.designsystem.*
import com.cartvlab.core.model.Capability
import com.cartvlab.core.model.CapabilityStatus

@Composable
fun DiagnosticsScreen(
    facts: String,
    capabilities: List<Capability>,
    resultCount: Int,
    refresh: () -> Unit,
    export: (Uri, Boolean) -> Unit,
    record: (String, String) -> Unit,
    message: String?
) {
    val c = KhsTheme.colors
    val json = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/json")) { it?.let { export(it, true) } }
    val txt = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("text/plain")) { it?.let { export(it, false) } }
    var selected by remember { mutableStateOf("Wired Android Auto connection") }

    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 20.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text("Android Auto diagnostics", style = MaterialTheme.typography.headlineMedium)
            Text("Evidence before assumptions · $resultCount journal entries", style = MaterialTheme.typography.bodyMedium, color = c.muted)
        }

        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
            KhsPrimaryButton(text = "Refresh", onClick = refresh, icon = KhsIcons.Refresh)
            KhsOutlineButton(text = "JSON", onClick = { json.launch("carscreen-play.json") }, modifier = Modifier.weight(1f))
            KhsOutlineButton(text = "TXT", onClick = { txt.launch("carscreen-play.txt") }, modifier = Modifier.weight(1f))
        }

        message?.let { KhsStatusBanner(text = it, tone = KhsCardTone.SUCCESS) }

        SectionTitle("Capability matrix")
        capabilities.forEach { cap ->
            val tone = when (cap.status) {
                CapabilityStatus.SUPPORTED_AND_TESTED -> KhsCardTone.MINT
                CapabilityStatus.POTENTIALLY_SUPPORTED -> KhsCardTone.SKY
                CapabilityStatus.UNKNOWN -> KhsCardTone.BUTTER
                CapabilityStatus.TEST_FAILED, CapabilityStatus.NOT_SUPPORTED_BY_CURRENT_PUBLIC_API -> KhsCardTone.ERROR
            }
            KhsCard(tone = tone, padding = PaddingValues(18.dp)) {
                KhsBadge(
                    text = cap.status.name.replace('_', ' '),
                    containerColor = Color(0xFF161715).copy(alpha = 0.12f),
                    contentColor = LocalContentColor.current
                )
                Text(cap.name, style = MaterialTheme.typography.titleMedium)
                Text(cap.evidence, style = MaterialTheme.typography.bodySmall)
            }
        }

        SectionTitle("Confirmed device facts")
        KhsCard(tone = KhsCardTone.DARK, padding = PaddingValues(18.dp)) {
            Text(
                text = facts,
                style = MaterialTheme.typography.bodySmall.copy(fontFamily = FontFamily.Monospace),
                color = c.darkCardInk
            )
        }

        SectionTitle("Physical test journal")
        KhsCard(tone = KhsCardTone.NEUTRAL) {
            Text(
                "Manual reports are labeled USER_OBSERVATION and never promote Android Auto compatibility to SUPPORTED_AND_TESTED.",
                style = MaterialTheme.typography.bodySmall,
                color = c.muted
            )
            val tests = listOf(
                "Wired Android Auto connection",
                "Wireless Android Auto connection",
                "App present in car launcher",
                "Phone playback controls",
                "Persian subtitles",
                "Rotation and lifecycle",
                "Receiver video visible",
                "Capture teardown"
            )
            tests.forEach { test ->
                Surface(
                    onClick = { selected = test },
                    shape = RoundedCornerShape(KhsRadius.Sm),
                    color = if (selected == test) c.lime.copy(alpha = 0.28f) else Color.Transparent,
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Row(
                        Modifier.padding(horizontal = 8.dp, vertical = 6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        RadioButton(selected = selected == test, onClick = { selected = test })
                        Spacer(Modifier.width(6.dp))
                        Text(test, style = MaterialTheme.typography.bodyMedium)
                    }
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                KhsPrimaryButton(text = "Observed pass", onClick = { record(selected, "PASS") }, modifier = Modifier.weight(1f))
                KhsOutlineButton(text = "Fail", onClick = { record(selected, "FAIL") })
                KhsOutlineButton(text = "Unknown", onClick = { record(selected, "UNKNOWN") })
            }
        }
        Spacer(Modifier.height(12.dp))
    }
}
