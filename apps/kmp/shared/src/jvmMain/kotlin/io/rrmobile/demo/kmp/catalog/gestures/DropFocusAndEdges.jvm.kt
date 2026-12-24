package io.rrmobile.demo.kmp.catalog.gestures

import androidx.compose.ui.Modifier
import androidx.compose.ui.draganddrop.DragAndDropEvent
import androidx.compose.ui.draganddrop.DragAndDropTransferAction
import androidx.compose.ui.draganddrop.DragAndDropTransferData
import androidx.compose.ui.draganddrop.DragAndDropTransferable
import androidx.compose.ui.draganddrop.awtTransferable
import androidx.compose.ui.geometry.Offset
import java.awt.datatransfer.DataFlavor
import java.awt.datatransfer.StringSelection

internal actual fun fruitTransferData(fruit: String): DragAndDropTransferData =
    DragAndDropTransferData(
        transferable = DragAndDropTransferable(StringSelection(fruit)),
        supportedActions = listOf(DragAndDropTransferAction.Copy),
    )

internal actual fun DragAndDropEvent.carriesText(): Boolean =
    awtTransferable.isDataFlavorSupported(DataFlavor.stringFlavor)

internal actual fun DragAndDropEvent.droppedText(): String? =
    runCatching { awtTransferable.getTransferData(DataFlavor.stringFlavor) as? String }.getOrNull()

internal actual fun Modifier.pictureMagnifier(sourceCenter: () -> Offset): Modifier? = null
