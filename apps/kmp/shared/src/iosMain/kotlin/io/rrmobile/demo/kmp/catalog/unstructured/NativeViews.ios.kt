package io.rrmobile.demo.kmp.catalog.unstructured

import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.UIKitView
import androidx.compose.ui.viewinterop.UIKitViewController
import io.rrmobile.demo.kmp.platform.IosShell
import kotlinx.cinterop.CValue
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.readValue
import kotlinx.cinterop.useContents
import platform.CoreGraphics.CGContextFillEllipseInRect
import platform.CoreGraphics.CGContextSetFillColorWithColor
import platform.CoreGraphics.CGRect
import platform.CoreGraphics.CGRectMake
import platform.CoreGraphics.CGRectZero
import platform.UIKit.UIColor
import platform.UIKit.UIEvent
import platform.UIKit.UIFont
import platform.UIKit.UIGraphicsGetCurrentContext
import platform.UIKit.UILabel
import platform.UIKit.UIView
import platform.UIKit.UIViewContentMode
import platform.UIKit.accessibilityLabel

internal actual val nativeViewNames = NativeViewNames(
    api = "UIKitView",
    text = "UILabel",
    custom = "A custom UIView",
    toolkit = "UIKit",
)

@Composable
internal actual fun NativeText(text: String, color: Color, modifier: Modifier) {
    // A native view shows through a hole in the Compose drawing, so what is behind it is the
    // window, not the Compose screen. The view paints the screen's color itself.
    val background = MaterialTheme.colorScheme.background
    UIKitView(
        factory = {
            UILabel().apply {
                font = UIFont.systemFontOfSize(16.0)
                numberOfLines = 0
            }
        },
        update = {
            it.text = text
            it.textColor = color.toUIColor()
            it.backgroundColor = background.toUIColor()
        },
        // The label takes the box Compose gives it; Compose is not told how tall the text is.
        modifier = modifier.height(44.dp),
    )
}

@Composable
internal actual fun NativeCircles(colors: List<Color>, modifier: Modifier) {
    val background = MaterialTheme.colorScheme.background
    UIKitView(
        factory = { CirclesView() },
        update = {
            it.colors = colors.map { color -> color.toUIColor() }
            it.backgroundColor = background.toUIColor()
        },
        modifier = modifier,
    )
}

private fun Color.toUIColor() =
    UIColor(red = red.toDouble(), green = green.toDouble(), blue = blue.toDouble(), alpha = alpha.toDouble())

/** A custom UIView that draws five circles itself. A tap moves their colors one place along. */
@OptIn(ExperimentalForeignApi::class)
private class CirclesView : UIView(frame = CGRectZero.readValue()) {
    private var shift = 0

    var colors: List<UIColor> = listOf(UIColor.blueColor)
        set(value) {
            if (value != field) {
                field = value
                setNeedsDisplay()
            }
        }

    init {
        // A new drawing when the view changes size.
        contentMode = UIViewContentMode.UIViewContentModeRedraw
        accessibilityLabel = "Five circles drawn by a custom UIView"
    }

    override fun touchesEnded(touches: Set<*>, withEvent: UIEvent?) {
        super.touchesEnded(touches, withEvent)
        shift += 1
        setNeedsDisplay()
    }

    override fun drawRect(rect: CValue<CGRect>) {
        val context = UIGraphicsGetCurrentContext() ?: return
        val (width, height) = bounds.useContents { size.width to size.height }
        val count = 5
        val step = width / count
        val radius = minOf(step, height) * 0.4
        for (index in 0 until count) {
            CGContextSetFillColorWithColor(context, colors[(index + shift) % colors.size].CGColor)
            CGContextFillEllipseInRect(
                context,
                CGRectMake(step * index + step / 2 - radius, height / 2 - radius, radius * 2, radius * 2),
            )
        }
    }
}

@Composable
internal actual fun SwiftUiCard(modifier: Modifier) {
    val factory = IosShell.swiftUiCard
    if (factory == null) {
        Text(
            text = "The iOS shell gave no SwiftUI view.",
            style = MaterialTheme.typography.bodyMedium,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            modifier = Modifier.padding(vertical = 8.dp),
        )
    } else {
        UIKitViewController(factory = factory, modifier = modifier)
    }
}
