package io.rrmobile.demo.views.catalog.unstructured

import android.content.Context
import android.net.Uri
import android.view.Gravity
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.MediaController
import android.widget.VideoView
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatPlc05Binding
import io.rrmobile.demo.databinding.ViewsCatPlcV01Binding

/** The shop's bundled clip: an abstract gradient, eight seconds, silent. */
private fun clipUri(context: Context): Uri = Uri.parse("android.resource://${context.packageName}/${R.raw.product_clip}")

/**
 * PLC-05: the clip in two Media3 PlayerViews, each with a player of its own: one draws on a
 * SurfaceView, the other on a TextureView. A LegacyPlayerControlView under the second is tied to
 * its player too. The players start paused, loop, and are muted.
 *
 * It lives as long as the section's view: [release] it in onDestroyView, and [pause] it when the
 * page goes.
 */
@androidx.annotation.OptIn(markerClass = [UnstableApi::class])
internal class PlayersRow(private val binding: ViewsCatPlc05Binding) {

    private val onSurface: ExoPlayer = player(binding.root.context)
    private val onTexture: ExoPlayer = player(binding.root.context)

    private val listener = object : Player.Listener {
        override fun onIsPlayingChanged(isPlaying: Boolean) = show()
    }

    init {
        binding.plc05SurfaceView.player = onSurface
        binding.plc05TextureView.player = onTexture
        binding.plc05LegacyControls.player = onTexture
        onSurface.addListener(listener)
        onTexture.addListener(listener)
        binding.plc05PlaySurface.setOnClickListener { toggle(onSurface) }
        binding.plc05PlayTexture.setOnClickListener { toggle(onTexture) }
        show()
    }

    private fun player(context: Context): ExoPlayer = ExoPlayer.Builder(context).build().apply {
        setMediaItem(MediaItem.fromUri(clipUri(context)))
        repeatMode = Player.REPEAT_MODE_ONE
        volume = 0f
        prepare()
    }

    private fun toggle(player: Player) = if (player.isPlaying) player.pause() else player.play()

    private fun show() {
        fun state(player: Player) = if (player.isPlaying) "playing" else "paused"
        binding.plc05PlaySurface.text = if (onSurface.isPlaying) "Pause" else "Play"
        binding.plc05PlayTexture.text = if (onTexture.isPlaying) "Pause" else "Play"
        binding.plc05State.text = "SurfaceView: ${state(onSurface)}. TextureView: ${state(onTexture)}"
    }

    fun pause() {
        onSurface.pause()
        onTexture.pause()
    }

    fun release() {
        binding.plc05SurfaceView.player = null
        binding.plc05TextureView.player = null
        binding.plc05LegacyControls.player = null
        listOf(onSurface, onTexture).forEach {
            it.removeListener(listener)
            it.release()
        }
    }
}

/**
 * PLC-V01: the clip in the platform's VideoView. A tap on the video shows its MediaController,
 * which is a window of its own. The video starts paused, on its first picture, and loops muted.
 */
internal class VideoViewRow(binding: ViewsCatPlcV01Binding) {

    // A VideoView asks for focus when it is made. Made in the layout, it would take that focus
    // into the page and scroll the page down to it, so it is made here and lets go of it first.
    private val video = VideoView(binding.root.context).apply {
        id = R.id.plc_v01_video
        isFocusableInTouchMode = false
        clearFocus()
    }
    private val controller = MediaController(binding.root.context)

    init {
        binding.plcV01Frame.addView(
            video,
            FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.CENTER),
        )
        controller.setAnchorView(binding.plcV01Frame)
        video.setMediaController(controller)
        video.setOnPreparedListener { player ->
            player.isLooping = true
            player.setVolume(0f, 0f)
            // Shows the first picture instead of black.
            video.seekTo(1)
            // A VideoView that is prepared again while paused, as when the page comes back, shows
            // its controller until it is touched. It shows only on a tap here.
            video.post { if (!video.isPlaying) controller.hide() }
        }
        video.setVideoURI(clipUri(binding.root.context))
    }

    fun pause() {
        controller.hide()
        video.pause()
    }

    fun release() {
        controller.hide()
        video.stopPlayback()
    }
}
