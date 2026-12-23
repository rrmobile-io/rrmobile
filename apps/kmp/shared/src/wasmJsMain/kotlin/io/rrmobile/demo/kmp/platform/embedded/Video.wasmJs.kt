package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.viewinterop.HtmlElementView
import io.rrmobile.demo.kmp.resources.Res
import kotlin.js.ExperimentalWasmJsInterop
import kotlinx.browser.document
import org.w3c.dom.HTMLVideoElement

// play() gives back a JavaScript promise, which Kotlin marks as experimental to touch.
@OptIn(ExperimentalWasmJsInterop::class)
@Composable
actual fun PlatformVideo(state: VideoState, modifier: Modifier, ownLayer: Boolean) {
    HtmlElementView(
        factory = {
            (document.createElement("video") as HTMLVideoElement).apply {
                src = Res.getUri(PRODUCT_CLIP)
                loop = true
                muted = true
                // A phone's browser would otherwise open the video on the whole screen.
                setAttribute("playsinline", "")
                style.setProperty("object-fit", "contain")
                style.backgroundColor = "black"
                addEventListener("play") { state.playing = true }
                addEventListener("pause") { state.playing = false }
                state.onPlay = { play() }
                state.onPause = { pause() }
            }
        },
        modifier = modifier,
        onRelease = {
            state.onPlay = null
            state.onPause = null
            state.playing = false
            it.pause()
        },
    )
}
