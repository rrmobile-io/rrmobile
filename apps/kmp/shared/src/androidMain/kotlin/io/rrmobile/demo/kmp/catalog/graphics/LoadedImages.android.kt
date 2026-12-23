package io.rrmobile.demo.kmp.catalog.graphics

import androidx.compose.animation.graphics.ExperimentalAnimationGraphicsApi
import androidx.compose.animation.graphics.res.animatedVectorResource
import androidx.compose.animation.graphics.res.rememberAnimatedVectorPainter
import androidx.compose.animation.graphics.vector.AnimatedImageVector
import androidx.compose.foundation.Image
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.shared.R
import kotlinx.coroutines.delay

// The animated vector API of Compose is experimental as a whole.
@OptIn(ExperimentalAnimationGraphicsApi::class)
@Composable
internal actual fun AnimatedVectorSamples() {
    // The two files are Android resources of this module, in androidMain/res/drawable.
    val check = AnimatedImageVector.animatedVectorResource(R.drawable.avd_check)
    val plus = AnimatedImageVector.animatedVectorResource(R.drawable.avd_plus_to_close)
    var checkAtEnd by remember { mutableStateOf(false) }
    var plusAtEnd by remember { mutableStateOf(false) }
    var loop by remember { mutableStateOf(false) }
    val tint = ColorFilter.tint(MaterialTheme.colorScheme.onSurface)

    LaunchedEffect(loop) {
        while (loop) {
            delay(1400)
            checkAtEnd = !checkAtEnd
            plusAtEnd = !plusAtEnd
        }
    }

    Tiles {
        Tile(label = if (checkAtEnd) "Check: drawn" else "Check: empty") {
            Image(
                painter = rememberAnimatedVectorPainter(check, checkAtEnd),
                contentDescription = "Check mark in a ring",
                modifier = Modifier
                    .size(88.dp)
                    .clip(MaterialTheme.shapes.medium)
                    .clickable { checkAtEnd = !checkAtEnd }
                    .padding(8.dp)
                    .testTag("GFX-06-check"),
                colorFilter = tint,
            )
        }
        Tile(label = if (plusAtEnd) "Plus: turned to a cross" else "Plus") {
            Image(
                painter = rememberAnimatedVectorPainter(plus, plusAtEnd),
                contentDescription = if (plusAtEnd) "Close" else "Add",
                modifier = Modifier
                    .size(88.dp)
                    .clip(MaterialTheme.shapes.medium)
                    .clickable { plusAtEnd = !plusAtEnd }
                    .padding(8.dp)
                    .testTag("GFX-06-plus"),
                colorFilter = tint,
            )
        }
    }
    Spacer(Modifier.height(8.dp))
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(
            text = "Play back and forth without end",
            modifier = Modifier.weight(1f),
            style = MaterialTheme.typography.bodyMedium,
        )
        Switch(checked = loop, onCheckedChange = { loop = it }, modifier = Modifier.testTag("GFX-06-loop"))
    }
}
