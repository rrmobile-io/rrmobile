package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import io.rrmobile.demo.kmp.catalog.components.TargetNotice
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget

/** The shop's bundled clip: eight seconds, silent, an abstract gradient made for this app. */
const val PRODUCT_CLIP = "files/product_clip.mp4"

/** The play and pause of one [PlatformVideo], for the buttons around it. */
@Stable
class VideoState {
    /** What the player says it is doing, not what was last asked of it. */
    var playing by mutableStateOf(false)
        internal set

    internal var onPlay: (() -> Unit)? = null
    internal var onPause: (() -> Unit)? = null

    fun play() {
        onPlay?.invoke()
    }

    fun pause() {
        onPause?.invoke()
    }

    fun toggle() {
        if (playing) pause() else play()
    }
}

/** False where the target has no player: Compose for desktop brings none. */
val videoOnTarget: Boolean = currentTarget != Target.Desktop

/**
 * False where Compose cannot draw over the video. In a browser the `<video>` element lies over
 * the canvas Compose draws on, so buttons go beside the video, not on it.
 */
val videoTakesOverlay: Boolean = currentTarget != Target.Web

/** What the target calls its player, for a row's title. */
val videoPlayerName: String = when (currentTarget) {
    Target.Android -> "Media3 player"
    Target.Ios -> "AVPlayer"
    Target.Web -> "A <video> element"
    Target.Desktop -> "A video player"
}

/**
 * The target's own player with [PRODUCT_CLIP]: Media3 on Android, AVPlayer on iOS, a `<video>`
 * element in a browser. It starts paused, has no sound and loops.
 *
 * @param ownLayer Android only: draw on a SurfaceView, in a layer of its own behind the window,
 * and not on a TextureView inside it.
 */
@Composable
expect fun PlatformVideo(state: VideoState, modifier: Modifier = Modifier, ownLayer: Boolean = false)

/** Stands where the video would be on a target without a player. */
@Composable
fun VideoNotice(modifier: Modifier = Modifier) {
    TargetNotice(what = "A video player", why = "is not part of Compose for desktop", modifier = modifier)
}
