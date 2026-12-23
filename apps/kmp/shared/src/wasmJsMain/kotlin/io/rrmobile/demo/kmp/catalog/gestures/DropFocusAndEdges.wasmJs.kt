@file:OptIn(kotlin.js.ExperimentalWasmJsInterop::class)

package io.rrmobile.demo.kmp.catalog.gestures

import androidx.compose.ui.Modifier
import androidx.compose.ui.draganddrop.DragAndDropEvent
import androidx.compose.ui.draganddrop.DragAndDropTransferData
import androidx.compose.ui.draganddrop.domDataTransferOrNull
import androidx.compose.ui.geometry.Offset
import org.w3c.dom.DataTransfer

// The browser's own object for dragged data, made and read in JavaScript.
private fun plainTextTransfer(text: String): DataTransfer =
    js("{ const transfer = new DataTransfer(); transfer.setData('text/plain', text); return transfer; }")

private fun hasPlainText(transfer: DataTransfer): Boolean = js("transfer.types.includes('text/plain')")

private fun plainText(transfer: DataTransfer): String = js("transfer.getData('text/plain')")

internal actual fun fruitTransferData(fruit: String): DragAndDropTransferData =
    DragAndDropTransferData(plainTextTransfer(fruit))

internal actual fun DragAndDropEvent.carriesText(): Boolean =
    transferData?.domDataTransferOrNull?.let(::hasPlainText) == true

// A browser gives the text only on the drop itself, and an empty string when there is none.
internal actual fun DragAndDropEvent.droppedText(): String? =
    transferData?.domDataTransferOrNull?.let(::plainText)?.takeIf { it.isNotEmpty() }

internal actual fun Modifier.pictureMagnifier(sourceCenter: () -> Offset): Modifier? = null
