package io.rrmobile.demo.kmp.catalog.unstructured

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color

/**
 * What a target calls the pieces of catalog row PLC-01.
 *
 * @param api the composable that holds a view of the target's toolkit, such as "AndroidView"
 * @param text the view that shows text, such as "TextView"
 * @param custom the view that draws itself, such as "A custom View"
 * @param toolkit what lays the text out and draws it, such as "the View system"
 */
internal class NativeViewNames(val api: String, val text: String, val custom: String, val toolkit: String)

internal expect val nativeViewNames: NativeViewNames

/**
 * [text] in the target's own text view: a TextView on Android, a UILabel on iOS, a JLabel on
 * desktop and a `<p>` element in a browser.
 */
@Composable
internal expect fun NativeText(text: String, color: Color, modifier: Modifier = Modifier)

/**
 * Five circles drawn by a view of the target's own toolkit, not by Compose. A tap moves their
 * [colors] one place along.
 */
@Composable
internal expect fun NativeCircles(colors: List<Color>, modifier: Modifier = Modifier)

/**
 * The SwiftUI view the iOS shell hands over, for catalog row PLC-K01. Only iOS has one; the row
 * shows a notice on the other targets and never calls this there.
 */
@Composable
internal expect fun SwiftUiCard(modifier: Modifier = Modifier)
