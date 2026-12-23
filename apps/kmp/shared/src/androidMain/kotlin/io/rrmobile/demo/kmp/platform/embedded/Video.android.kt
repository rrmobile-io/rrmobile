package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.key
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.compose.PlayerSurface
import androidx.media3.ui.compose.SURFACE_TYPE_SURFACE_VIEW
import androidx.media3.ui.compose.SURFACE_TYPE_TEXTURE_VIEW
import io.rrmobile.demo.kmp.resources.Res

@Composable
actual fun PlatformVideo(state: VideoState, modifier: Modifier, ownLayer: Boolean) {
    val context = LocalContext.current
    val player = remember {
        ExoPlayer.Builder(context).build().apply {
            // A Compose resource is an asset on Android, and Media3 plays `file:///android_asset/`.
            setMediaItem(MediaItem.fromUri(Res.getUri(PRODUCT_CLIP)))
            repeatMode = Player.REPEAT_MODE_ONE
            volume = 0f
            prepare()
        }
    }
    DisposableEffect(player, state) {
        val listener = object : Player.Listener {
            override fun onIsPlayingChanged(isPlaying: Boolean) {
                state.playing = isPlaying
            }
        }
        player.addListener(listener)
        state.onPlay = { player.play() }
        state.onPause = { player.pause() }
        onDispose {
            state.onPlay = null
            state.onPause = null
            state.playing = false
            player.removeListener(listener)
            player.release()
        }
    }
    // A TextureView scrolls and clips like any other content. A SurfaceView is a layer of its own.
    key(ownLayer) {
        PlayerSurface(
            player = player,
            surfaceType = if (ownLayer) SURFACE_TYPE_SURFACE_VIEW else SURFACE_TYPE_TEXTURE_VIEW,
            modifier = modifier,
        )
    }
}
