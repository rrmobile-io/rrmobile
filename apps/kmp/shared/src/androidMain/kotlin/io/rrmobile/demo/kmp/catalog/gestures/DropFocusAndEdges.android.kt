package io.rrmobile.demo.kmp.catalog.gestures

import android.content.ClipData
import android.content.ClipDescription
import androidx.compose.foundation.magnifier
import androidx.compose.ui.Modifier
import androidx.compose.ui.draganddrop.DragAndDropEvent
import androidx.compose.ui.draganddrop.DragAndDropTransferData
import androidx.compose.ui.draganddrop.mimeTypes
import androidx.compose.ui.draganddrop.toAndroidDragEvent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp

internal actual fun fruitTransferData(fruit: String): DragAndDropTransferData =
    DragAndDropTransferData(clipData = ClipData.newPlainText("fruit", fruit))

internal actual fun DragAndDropEvent.carriesText(): Boolean =
    mimeTypes().contains(ClipDescription.MIMETYPE_TEXT_PLAIN)

internal actual fun DragAndDropEvent.droppedText(): String? {
    val clip = toAndroidDragEvent().clipData ?: return null
    if (clip.itemCount == 0) return null
    return clip.getItemAt(0).text?.toString()
}

internal actual fun Modifier.pictureMagnifier(sourceCenter: () -> Offset): Modifier? =
    magnifier(
        sourceCenter = { sourceCenter() },
        zoom = 2f,
        size = DpSize(width = 120.dp, height = 72.dp),
        cornerRadius = 12.dp,
    )
