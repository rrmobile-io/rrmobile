package io.rrmobile.demo.kmp.catalog.gestures

import androidx.compose.ui.Modifier
import androidx.compose.ui.draganddrop.DragAndDropEvent
import androidx.compose.ui.draganddrop.DragAndDropTransferData
import androidx.compose.ui.geometry.Offset
import platform.Foundation.NSItemProvider
import platform.Foundation.NSString
import platform.Foundation.create
import platform.UIKit.UIDragItem

/** The type name iOS gives plain text. */
private const val PLAIN_TEXT = "public.utf8-plain-text"

@OptIn(kotlinx.cinterop.BetaInteropApi::class)
internal actual fun fruitTransferData(fruit: String): DragAndDropTransferData {
    // The provider is what another app would receive. The local object stays inside this app
    // and can be read at once on the drop; a provider only answers later.
    val item = UIDragItem(itemProvider = NSItemProvider(item = NSString.create(string = fruit), typeIdentifier = PLAIN_TEXT))
    item.localObject = fruit
    return DragAndDropTransferData(items = listOf(item))
}

internal actual fun DragAndDropEvent.carriesText(): Boolean =
    items.any { it.localObject is String || it.itemProvider.hasItemConformingToTypeIdentifier(PLAIN_TEXT) }

internal actual fun DragAndDropEvent.droppedText(): String? =
    items.firstNotNullOfOrNull { it.localObject as? String }

internal actual fun Modifier.pictureMagnifier(sourceCenter: () -> Offset): Modifier? = null
