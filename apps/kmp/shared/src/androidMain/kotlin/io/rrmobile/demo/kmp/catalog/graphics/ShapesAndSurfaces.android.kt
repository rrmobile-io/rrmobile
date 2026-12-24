package io.rrmobile.demo.kmp.catalog.graphics

import android.graphics.Paint
import android.view.Surface
import androidx.compose.foundation.AndroidEmbeddedExternalSurface
import androidx.compose.foundation.AndroidExternalSurface
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import kotlinx.coroutines.flow.first

/**
 * Draws into [surface] on every frame for as long as the caller's coroutine lives: a background
 * whose color goes around the color wheel every four seconds, and a bar that crosses it.
 * While [running] gives false it draws nothing and waits.
 */
private suspend fun drawFrames(surface: Surface, running: () -> Boolean) {
    val paint = Paint()
    val hsv = FloatArray(3)
    var drawn = false
    while (true) {
        // One frame is always drawn, so a paused surface is not left empty.
        if (drawn && !running()) snapshotFlow(running).first { it }
        withFrameNanos { nanos ->
            if (!surface.isValid) return@withFrameNanos
            val canvas = runCatching { surface.lockCanvas(null) }.getOrNull() ?: return@withFrameNanos
            val phase = (nanos / 1_000_000L % 4_000L) / 4_000f
            hsv[0] = phase * 360f
            hsv[1] = 0.3f
            hsv[2] = 0.92f
            canvas.drawColor(android.graphics.Color.HSVToColor(hsv))
            hsv[0] = (phase * 360f + 180f) % 360f
            hsv[1] = 0.7f
            hsv[2] = 0.45f
            paint.color = android.graphics.Color.HSVToColor(hsv)
            val barWidth = canvas.width / 6f
            val left = (canvas.width + barWidth) * phase - barWidth
            canvas.drawRect(left, 0f, left + barWidth, canvas.height.toFloat(), paint)
            try {
                surface.unlockCanvasAndPost(canvas)
            } catch (_: IllegalStateException) {
                // The surface went away between the lock and the post.
            } catch (_: IllegalArgumentException) {
            }
            drawn = true
        }
    }
}

@Composable
internal actual fun ExternalSurfaceSamples() {
    var running by remember { mutableStateOf(true) }
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(
            text = "Keep drawing",
            modifier = Modifier.weight(1f),
            style = MaterialTheme.typography.bodyMedium,
        )
        Switch(checked = running, onCheckedChange = { running = it }, modifier = Modifier.testTag("GFX-13-running"))
    }

    Caption(text = "AndroidExternalSurface: a SurfaceView, in a layer of its own under the window")
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(96.dp)
            // This clip is needed on older Android (seen on Android 10). A SurfaceView
            // clears the window where it sits, so that its own layer shows through, and
            // the view that holds it in Compose does not clip its children. Without the
            // clip the clear takes the whole page with it: everything drawn before the
            // surface is gone, at any scroll position.
            .clipToBounds()
            .testTag("GFX-13-external"),
    ) {
        AndroidExternalSurface(modifier = Modifier.fillMaxSize()) {
            onSurface { surface, _, _ -> drawFrames(surface) { running } }
        }
    }
    Spacer(Modifier.height(4.dp))
    Caption(text = "AndroidEmbeddedExternalSurface: a TextureView, drawn in the window like any element")
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .height(96.dp)
            .testTag("GFX-13-embedded"),
    ) {
        AndroidEmbeddedExternalSurface(modifier = Modifier.fillMaxSize()) {
            onSurface { surface, _, _ -> drawFrames(surface) { running } }
        }
    }
}
