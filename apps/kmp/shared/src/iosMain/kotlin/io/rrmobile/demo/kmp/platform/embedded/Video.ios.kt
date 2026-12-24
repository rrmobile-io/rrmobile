package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.viewinterop.UIKitInteropProperties
import androidx.compose.ui.viewinterop.UIKitView
import io.rrmobile.demo.kmp.resources.Res
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.readValue
import platform.AVFoundation.AVLayerVideoGravityResizeAspect
import platform.AVFoundation.AVPlayer
import platform.AVFoundation.AVPlayerItemDidPlayToEndTimeNotification
import platform.AVFoundation.AVPlayerLayer
import platform.AVFoundation.currentItem
import platform.AVFoundation.muted
import platform.AVFoundation.pause
import platform.AVFoundation.play
import platform.AVFoundation.seekToTime
import platform.CoreGraphics.CGRectZero
import platform.CoreMedia.CMTimeMake
import platform.Foundation.NSNotificationCenter
import platform.Foundation.NSOperationQueue
import platform.Foundation.NSURL
import platform.QuartzCore.CATransaction
import platform.UIKit.UIColor
import platform.UIKit.UIView

@OptIn(ExperimentalForeignApi::class)
@Composable
actual fun PlatformVideo(state: VideoState, modifier: Modifier, ownLayer: Boolean) {
    val player = remember {
        // A Compose resource is a file in the app's bundle on iOS.
        AVPlayer(uRL = NSURL(string = Res.getUri(PRODUCT_CLIP))).apply { muted = true }
    }
    DisposableEffect(player, state) {
        // AVPlayer has no loop setting: at the end, go to the start and play again.
        val atEnd = NSNotificationCenter.defaultCenter.addObserverForName(
            name = AVPlayerItemDidPlayToEndTimeNotification,
            `object` = player.currentItem,
            queue = NSOperationQueue.mainQueue,
        ) {
            player.seekToTime(CMTimeMake(value = 0, timescale = 1))
            player.play()
        }
        // The player does what it is told at once, so what was asked is what it is doing.
        state.onPlay = {
            player.play()
            state.playing = true
        }
        state.onPause = {
            player.pause()
            state.playing = false
        }
        onDispose {
            state.onPlay = null
            state.onPause = null
            state.playing = false
            NSNotificationCenter.defaultCenter.removeObserver(atEnd)
            player.pause()
        }
    }
    UIKitView(
        factory = { PlayerView(player) },
        modifier = modifier,
        // Nothing in the view answers a touch, so touches stay with Compose: the page under the
        // video scrolls, and the buttons over it work at once.
        properties = UIKitInteropProperties(interactionMode = null),
    )
}

/** A view that keeps the player's layer as large as itself. */
@OptIn(ExperimentalForeignApi::class)
private class PlayerView(player: AVPlayer) : UIView(frame = CGRectZero.readValue()) {
    private val playerLayer = AVPlayerLayer.playerLayerWithPlayer(player).apply {
        videoGravity = AVLayerVideoGravityResizeAspect
    }

    init {
        backgroundColor = UIColor.blackColor
        layer.addSublayer(playerLayer)
    }

    override fun layoutSubviews() {
        super.layoutSubviews()
        // Without a transaction the layer would slide to its new size.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer.frame = bounds
        CATransaction.commit()
    }
}
