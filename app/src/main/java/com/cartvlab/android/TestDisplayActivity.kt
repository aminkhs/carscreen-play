package com.cartvlab.android

import android.os.Build
import android.os.Bundle
import android.view.Display
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.unit.dp
import androidx.core.view.WindowCompat
import com.cartvlab.core.common.EvidenceJournal
import com.cartvlab.core.designsystem.*
import com.cartvlab.core.model.RenderStats
import dagger.hilt.android.AndroidEntryPoint
import javax.inject.Inject

@AndroidEntryPoint
class TestDisplayActivity : ComponentActivity() {
    @Inject lateinit var journal: EvidenceJournal
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val id = if (Build.VERSION.SDK_INT >= 30) {
            display?.displayId ?: Display.DEFAULT_DISPLAY
        } else {
            @Suppress("DEPRECATION")
            windowManager.defaultDisplay.displayId
        }
        if (id != Display.DEFAULT_DISPLAY) { finish(); return }
        enableEdgeToEdge()
        setContent {
            DisposableEffect(Unit) {
                val controller = WindowCompat.getInsetsController(window, window.decorView)
                controller.isAppearanceLightStatusBars = false
                controller.isAppearanceLightNavigationBars = false
                onDispose {}
            }
            LabTheme("Dark") {
                val c = KhsTheme.colors
                var frames by remember { mutableLongStateOf(0) }
                var fps by remember { mutableDoubleStateOf(0.0) }
                var width by remember { mutableIntStateOf(0) }
                var height by remember { mutableIntStateOf(0) }
                LaunchedEffect(Unit) {
                    val start = withFrameNanos { it }
                    while (true) withFrameNanos { now ->
                        frames++
                        fps = frames * 1_000_000_000.0 / (now - start).coerceAtLeast(1)
                        if (frames % 30L == 0L) journal.renderStats.value = RenderStats(frames, fps, width, height)
                    }
                }
                Column(
                    Modifier
                        .fillMaxSize()
                        .background(c.canvas)
                        .safeDrawingPadding()
                        .padding(20.dp),
                    verticalArrangement = Arrangement.spacedBy(14.dp)
                ) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                        KhsBadge("PHONE DISPLAY TEST", containerColor = c.lime, contentColor = c.limeInk)
                        KhsBadge("%.1f FPS".format(fps), containerColor = c.surfaceAlt, contentColor = c.ink)
                    }
                    Text(
                        "Display $id · ${width} × ${height} px · Frame $frames",
                        style = MaterialTheme.typography.titleMedium,
                        color = c.ink
                    )
                    Text(
                        "Connection: UNKNOWN. This verifies phone surface rendering, not Android Auto video support.",
                        style = MaterialTheme.typography.bodySmall,
                        color = c.muted
                    )
                    Canvas(
                        Modifier
                            .fillMaxWidth()
                            .weight(1f)
                            .clip(RoundedCornerShape(KhsRadius.Card))
                            .onSizeChanged { width = it.width; height = it.height }
                    ) {
                        val colors = listOf(Color.White, Color.Yellow, Color.Cyan, Color.Green, Color.Magenta, Color.Red, Color.Blue)
                        colors.forEachIndexed { i, color -> drawRect(color, Offset(i * size.width / 7, 0f), Size(size.width / 7, size.height)) }
                        val x = (frames % 180) / 180f * size.width
                        drawLine(Color(0xFF161715), Offset(x, 0f), Offset(x, size.height), 8f)
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
                        KhsPrimaryButton(
                            text = "Open video output test",
                            onClick = {
                                setResult(android.app.Activity.RESULT_OK)
                                finish()
                            },
                            modifier = Modifier.weight(1f)
                        )
                        KhsOutlineButton(text = "Back", onClick = { finish() })
                    }
                }
            }
        }
    }
}
