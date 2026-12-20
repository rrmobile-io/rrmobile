package io.rrmobile.demo.views.shop.details

import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.net.Uri
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import androidx.core.graphics.ColorUtils
import androidx.fragment.app.DialogFragment
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView
import com.google.android.material.button.MaterialButton
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsShopDetailsSizeGuideBinding
import io.rrmobile.demo.views.ui.themeColor

/**
 * PLC-05: a Media3 player with a bundled, silent, eight-second clip (res/raw/product_clip.mp4,
 * an abstract gradient made for this app). It starts paused and loops. [button] plays and
 * pauses it; the player's own controls are off.
 *
 * It lives as long as the screen's view: make it in onViewCreated and [release] it in
 * onDestroyView.
 */
internal class ProductVideo(private val playerView: PlayerView, private val button: MaterialButton) {

    private val player: ExoPlayer = ExoPlayer.Builder(playerView.context).build()

    private val listener = object : Player.Listener {
        override fun onIsPlayingChanged(isPlaying: Boolean) = showButton(isPlaying)
    }

    init {
        val context = playerView.context
        val clip = Uri.parse("android.resource://${context.packageName}/${R.raw.product_clip}")
        player.setMediaItem(MediaItem.fromUri(clip))
        player.repeatMode = Player.REPEAT_MODE_ONE
        player.volume = 0f
        player.prepare()
        player.addListener(listener)
        playerView.player = player
        showButton(playing = false)
        button.setOnClickListener { if (player.isPlaying) player.pause() else player.play() }
    }

    fun pause() = player.pause()

    fun release() {
        playerView.player = null
        player.removeListener(listener)
        player.release()
    }

    private fun showButton(playing: Boolean) {
        button.setIconResource(if (playing) R.drawable.ic_pause else R.drawable.ic_play_arrow)
        button.contentDescription = if (playing) "Pause video" else "Play video"
    }
}

/**
 * PLC-03: the size guide, a bundled HTML page shown in a WebView inside a dialog. The dialog is
 * a fragment, so it is still open after the activity is made again for a new setting.
 */
class SizeGuideDialogFragment : DialogFragment() {

    private var web: WebView? = null

    // A dialog's theme has colors of its own for a floating window. The guide is laid out with
    // the activity's theme instead, so it has the colors of the screen under it.
    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View =
        inflater.cloneInContext(requireActivity()).inflate(R.layout.views_shop_details_size_guide, container, false)

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        val binding = ViewsShopDetailsSizeGuideBinding.bind(view)
        // The web view is cut to the rounded corners of the background.
        binding.root.clipToOutline = true
        binding.shp07SizeGuideClose.setOnClickListener { dismiss() }

        val context = view.context
        val dark = ColorUtils.calculateLuminance(context.themeColor(android.R.attr.colorBackground)) < 0.5
        val web = binding.shp07SizeGuideWeb
        this.web = web
        // The page has no scripts. JavaScript stays off.
        web.settings.javaScriptEnabled = false
        web.setBackgroundColor(Color.TRANSPARENT)
        val html = context.assets.open("size_guide.html").bufferedReader().use { it.readText() }
            .replace("{{theme}}", if (dark) "dark" else "light")
        web.loadDataWithBaseURL("file:///android_asset/", html, "text/html", "utf-8", null)
    }

    override fun onStart() {
        super.onStart()
        // Most of the screen, with the card's own rounded corners and nothing behind them.
        val screen = resources.displayMetrics
        dialog?.window?.apply {
            setBackgroundDrawable(ColorDrawable(Color.TRANSPARENT))
            setLayout((screen.widthPixels * WIDTH).toInt(), (screen.heightPixels * HEIGHT).toInt())
        }
    }

    override fun onDestroyView() {
        web?.destroy()
        web = null
        super.onDestroyView()
    }

    private companion object {
        const val WIDTH = 0.92f
        const val HEIGHT = 0.8f
    }
}
