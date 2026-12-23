package io.rrmobile.demo.kmp.shop.details

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.FilledIconButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import io.rrmobile.demo.kmp.platform.embedded.PlatformVideo
import io.rrmobile.demo.kmp.platform.embedded.PlatformWebView
import io.rrmobile.demo.kmp.platform.embedded.VideoNotice
import io.rrmobile.demo.kmp.platform.embedded.VideoState
import io.rrmobile.demo.kmp.platform.embedded.WebViewNotice
import io.rrmobile.demo.kmp.platform.embedded.rememberBundledPages
import io.rrmobile.demo.kmp.platform.embedded.videoOnTarget
import io.rrmobile.demo.kmp.platform.embedded.videoTakesOverlay
import io.rrmobile.demo.kmp.platform.embedded.webViewOnTarget
import io.rrmobile.demo.kmp.resources.Res
import io.rrmobile.demo.kmp.resources.ic_close
import io.rrmobile.demo.kmp.resources.ic_pause
import io.rrmobile.demo.kmp.resources.ic_play_arrow
import org.jetbrains.compose.resources.painterResource

/**
 * PLC-05: the target's own player with a bundled, silent, eight-second clip
 * (files/product_clip.mp4, an abstract gradient made for this app). It starts paused and loops.
 * Desktop has no player and shows a notice.
 */
@Composable
fun ProductVideo(modifier: Modifier = Modifier) {
    if (!videoOnTarget) {
        VideoNotice(modifier = modifier)
        return
    }
    val video = remember { VideoState() }
    LifecycleEventEffect(Lifecycle.Event.ON_PAUSE) { video.pause() }

    Column(modifier = modifier, verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .aspectRatio(16f / 9f)
                .clip(MaterialTheme.shapes.medium)
                .background(Color.Black)
                .testTag("SHP-07-video"),
        ) {
            // On Android a TextureView surface, so the video scrolls and clips like any other content.
            PlatformVideo(state = video, modifier = Modifier.fillMaxSize())
            if (videoTakesOverlay) {
                VideoLabel(modifier = Modifier.align(Alignment.TopStart).padding(12.dp))
                VideoPlayButton(video = video, modifier = Modifier.align(Alignment.Center))
            }
        }
        // Where Compose cannot draw over the video, the label and the button go under it.
        if (!videoTakesOverlay) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                VideoPlayButton(video = video)
                VideoLabel()
            }
        }
    }
}

@Composable
private fun VideoLabel(modifier: Modifier = Modifier) {
    Surface(
        shape = MaterialTheme.shapes.extraSmall,
        color = Color.Black.copy(alpha = 0.5f),
        contentColor = Color.White,
        modifier = modifier,
    ) {
        Text(
            text = "Demo clip",
            style = MaterialTheme.typography.labelMedium,
            modifier = Modifier.padding(horizontal = 8.dp, vertical = 2.dp),
        )
    }
}

@Composable
private fun VideoPlayButton(video: VideoState, modifier: Modifier = Modifier) {
    FilledIconButton(
        onClick = { video.toggle() },
        colors = IconButtonDefaults.filledIconButtonColors(
            containerColor = Color.White.copy(alpha = 0.9f),
            contentColor = Color.Black,
        ),
        modifier = modifier.testTag("SHP-07-video-play"),
    ) {
        Icon(
            painter = painterResource(if (video.playing) Res.drawable.ic_pause else Res.drawable.ic_play_arrow),
            contentDescription = if (video.playing) "Pause video" else "Play video",
        )
    }
}

/** PLC-03: the size guide, a bundled HTML page shown in the target's web view inside a dialog. */
@Composable
fun SizeGuideDialog(onDismiss: () -> Unit) {
    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(usePlatformDefaultWidth = false),
    ) {
        Surface(
            shape = MaterialTheme.shapes.large,
            color = MaterialTheme.colorScheme.background,
            modifier = Modifier
                .fillMaxWidth(0.92f)
                .fillMaxHeight(0.8f)
                .testTag("SHP-07-size-guide"),
        ) {
            Column {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(start = 20.dp, end = 4.dp, top = 4.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        text = "Size guide",
                        style = MaterialTheme.typography.titleMedium,
                        modifier = Modifier.weight(1f),
                    )
                    IconButton(onClick = onDismiss, modifier = Modifier.testTag("SHP-07-size-guide-close")) {
                        Icon(painter = painterResource(Res.drawable.ic_close), contentDescription = "Close")
                    }
                }
                HorizontalDivider()
                SizeGuideWebView(modifier = Modifier.fillMaxSize())
            }
        }
    }
}

@Composable
private fun SizeGuideWebView(modifier: Modifier = Modifier) {
    if (!webViewOnTarget) {
        Box(modifier = modifier.padding(16.dp)) { WebViewNotice() }
        return
    }
    val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
    // The page has no scripts. JavaScript stays off.
    val page = rememberBundledPages("size_guide.html", dark = dark, javaScript = false)
    if (page != null) {
        PlatformWebView(content = page, modifier = modifier.testTag("SHP-07-size-guide-web"))
    }
}
