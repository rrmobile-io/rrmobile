package io.rrmobile.demo.kmp.catalog.surfaces

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.sizeIn
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.CutCornerShape
import io.rrmobile.demo.kmp.platform.systemGestureExclusion
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.Checkbox
import androidx.compose.material3.Divider
import androidx.compose.material3.ElevatedCard
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Label
import androidx.compose.material3.ListItem
import androidx.compose.material3.ListItemDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedCard
import androidx.compose.material3.PlainTooltip
import androidx.compose.material3.SegmentedListItem
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.VerticalDivider
import androidx.compose.material3.rememberSliderState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Canvas
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Paint
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.boundsInWindow
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import org.jetbrains.compose.resources.vectorResource
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.SectionPage
import kotlin.math.roundToInt

/**
 * Catalog section SRF: surfaces, cards, list rows, dividers, badges and icons. Rows SRF-01 to
 * SRF-11. The Scaffold and Scrim rows (SRF-10, SRF-11) are in ScaffoldAndScrim.kt.
 */
@Composable
fun SurfacesSectionScreen(
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    SectionPage(title = "Surfaces and containers", tag = "SRF", onBack = onBack, onOpenSettings = onOpenSettings) {
        Surfaces()
        HorizontalDivider()
        Cards()
        HorizontalDivider()
        ListItems()
        HorizontalDivider()
        SegmentedListItems()
        HorizontalDivider()
        Dividers()
        HorizontalDivider()
        DeprecatedDivider()
        HorizontalDivider()
        Badges()
        HorizontalDivider()
        Icons()
        HorizontalDivider()
        Labels()
        HorizontalDivider()
        ScaffoldFrame()
        HorizontalDivider()
        ScrimBehindSheet()
    }
}

/** A small labelled surface, so one row can compare several variants. */
@Composable
private fun Swatch(
    label: String,
    modifier: Modifier = Modifier,
    shape: Shape = MaterialTheme.shapes.small,
    color: Color = MaterialTheme.colorScheme.surface,
    tonalElevation: Dp = 0.dp,
    shadowElevation: Dp = 0.dp,
    border: BorderStroke? = null,
) {
    Surface(
        modifier = modifier.size(width = 96.dp, height = 64.dp),
        shape = shape,
        color = color,
        tonalElevation = tonalElevation,
        shadowElevation = shadowElevation,
        border = border,
    ) {
        Box(contentAlignment = Alignment.Center) {
            Text(text = label, style = MaterialTheme.typography.labelMedium)
        }
    }
}

@Composable
private fun Surfaces() {
    Element(id = "SRF-01", title = "Surface") {
        val scheme = MaterialTheme.colorScheme
        val spacing = Arrangement.spacedBy(12.dp)

        Caption(text = "Colors. The text color follows the surface color")
        FlowRow(horizontalArrangement = spacing, verticalArrangement = spacing) {
            Swatch(label = "surface", border = BorderStroke(1.dp, scheme.outlineVariant))
            Swatch(label = "container", color = scheme.surfaceContainerHighest)
            Swatch(label = "primary", color = scheme.primary)
            Swatch(label = "tertiary", color = scheme.tertiary)
            Swatch(label = "error", color = scheme.errorContainer)
        }

        Caption(text = "Tonal elevation: 0, 3 and 8 dp")
        FlowRow(horizontalArrangement = spacing, verticalArrangement = spacing) {
            listOf(0, 3, 8).forEach { level ->
                Swatch(label = "$level dp", tonalElevation = level.dp, border = BorderStroke(1.dp, scheme.outlineVariant))
            }
        }

        Caption(text = "Shadow: 0, 4 and 12 dp")
        FlowRow(
            modifier = Modifier.padding(bottom = 8.dp),
            horizontalArrangement = spacing,
            verticalArrangement = spacing,
        ) {
            listOf(0, 4, 12).forEach { level ->
                Swatch(label = "$level dp", color = scheme.surfaceContainerLowest, shadowElevation = level.dp)
            }
        }

        Caption(text = "Shapes")
        FlowRow(horizontalArrangement = spacing, verticalArrangement = spacing) {
            Swatch(label = "small", color = scheme.surfaceContainerHighest, shape = MaterialTheme.shapes.small)
            Swatch(label = "extra large", color = scheme.surfaceContainerHighest, shape = MaterialTheme.shapes.extraLarge)
            Swatch(label = "circle", color = scheme.surfaceContainerHighest, shape = CircleShape)
            Swatch(label = "cut corner", color = scheme.surfaceContainerHighest, shape = CutCornerShape(16.dp))
        }

        Caption(text = "Border")
        FlowRow(horizontalArrangement = spacing, verticalArrangement = spacing) {
            Swatch(label = "1 dp", border = BorderStroke(1.dp, scheme.outline))
            Swatch(label = "4 dp", border = BorderStroke(4.dp, scheme.tertiary), shape = MaterialTheme.shapes.large)
        }

        var taps by rememberSaveable { mutableIntStateOf(0) }
        var selected by rememberSaveable { mutableStateOf(false) }
        var checked by rememberSaveable { mutableStateOf(true) }
        Caption(text = "Clickable, selectable and toggleable surfaces")
        FlowRow(horizontalArrangement = spacing, verticalArrangement = spacing) {
            Surface(
                onClick = { taps++ },
                modifier = Modifier.testTag("SRF-01-clickable"),
                shape = MaterialTheme.shapes.medium,
                color = scheme.secondaryContainer,
            ) {
                Text(text = "Taps: $taps", modifier = Modifier.padding(horizontal = 20.dp, vertical = 16.dp))
            }
            Surface(
                selected = selected,
                onClick = { selected = !selected },
                modifier = Modifier.testTag("SRF-01-selectable"),
                shape = MaterialTheme.shapes.medium,
                color = if (selected) scheme.tertiary else scheme.surfaceContainerHighest,
            ) {
                Text(
                    text = if (selected) "Selected" else "Not selected",
                    modifier = Modifier.padding(horizontal = 20.dp, vertical = 16.dp),
                )
            }
            Surface(
                checked = checked,
                onCheckedChange = { checked = it },
                modifier = Modifier.testTag("SRF-01-toggleable"),
                shape = MaterialTheme.shapes.medium,
                color = if (checked) scheme.primary else scheme.surfaceContainerHighest,
            ) {
                Text(text = if (checked) "On" else "Off", modifier = Modifier.padding(horizontal = 20.dp, vertical = 16.dp))
            }
        }
    }
}

@Composable
private fun CardBody(title: String, body: String) {
    Row(modifier = Modifier.padding(16.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(painter = painterResource(Res.drawable.ic_local_shipping), contentDescription = null)
        Spacer(Modifier.width(16.dp))
        Column {
            Text(text = title, style = MaterialTheme.typography.titleMedium)
            Text(
                text = body,
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
    }
}

@Composable
private fun Cards() {
    Element(
        id = "SRF-02",
        title = "Card, ElevatedCard, OutlinedCard",
        note = "Each card holds an icon and two texts. The second card of each pair can be tapped.",
    ) {
        var taps by rememberSaveable { mutableIntStateOf(0) }
        val fill = Modifier.fillMaxWidth()
        Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Card(modifier = fill) { CardBody(title = "Card", body = "Static. Filled, no shadow.") }
            Card(onClick = { taps++ }, modifier = fill.testTag("SRF-02-card")) {
                CardBody(title = "Card, clickable", body = "Taps on any card: $taps")
            }
            ElevatedCard(modifier = fill) { CardBody(title = "ElevatedCard", body = "Static. Lifted by a shadow.") }
            ElevatedCard(onClick = { taps++ }, modifier = fill.testTag("SRF-02-elevated")) {
                CardBody(title = "ElevatedCard, clickable", body = "Taps on any card: $taps")
            }
            OutlinedCard(modifier = fill) { CardBody(title = "OutlinedCard", body = "Static. A border and no fill.") }
            OutlinedCard(onClick = { taps++ }, modifier = fill.testTag("SRF-02-outlined")) {
                CardBody(title = "OutlinedCard, clickable", body = "Taps on any card: $taps")
            }
        }
    }
}

@Composable
private fun ListItems() {
    Element(id = "SRF-03", title = "ListItem") {
        var notify by rememberSaveable { mutableStateOf(true) }
        var gift by rememberSaveable { mutableStateOf(false) }
        var taps by rememberSaveable { mutableIntStateOf(0) }
        val leading: @Composable () -> Unit = {
            Icon(painter = painterResource(Res.drawable.ic_receipt), contentDescription = null)
        }

        Caption(text = "One line")
        ListItem(leadingContent = leading) { Text(text = "Order RR-10482") }
        HorizontalDivider()

        Caption(text = "Two lines, with trailing text")
        ListItem(
            leadingContent = leading,
            supportingContent = { Text(text = "2 items · Delivered") },
            trailingContent = { Text(text = "$214.00") },
        ) { Text(text = "Order RR-10482") }
        HorizontalDivider()

        Caption(text = "Three lines: overline, headline and supporting text")
        ListItem(
            leadingContent = leading,
            overlineContent = { Text(text = "2 NOV 2026") },
            supportingContent = { Text(text = "Linen Button Midi and one more item, sent to your home address.") },
            trailingContent = { Icon(painter = painterResource(Res.drawable.ic_chevron_right), contentDescription = null) },
        ) { Text(text = "Order RR-10482") }
        HorizontalDivider()

        Caption(text = "Clickable row")
        ListItem(
            onClick = { taps++ },
            modifier = Modifier.testTag("SRF-03-clickable"),
            leadingContent = { Icon(painter = painterResource(Res.drawable.ic_store), contentDescription = null) },
            supportingContent = { Text(text = "Taps: $taps") },
            trailingContent = { Icon(painter = painterResource(Res.drawable.ic_chevron_right), contentDescription = null) },
        ) { Text(text = "Find a store") }
        HorizontalDivider()

        Caption(text = "Rows that hold a switch and a checkbox")
        ListItem(
            checked = notify,
            onCheckedChange = { notify = it },
            modifier = Modifier.testTag("SRF-03-switch"),
            leadingContent = { Icon(painter = painterResource(Res.drawable.ic_notifications), contentDescription = null) },
            trailingContent = { Switch(checked = notify, onCheckedChange = null) },
        ) { Text(text = "Order updates") }
        ListItem(
            checked = gift,
            onCheckedChange = { gift = it },
            modifier = Modifier.testTag("SRF-03-checkbox"),
            leadingContent = { Checkbox(checked = gift, onCheckedChange = null) },
            supportingContent = { Text(text = "Adds a card and hides the prices") },
        ) { Text(text = "This order is a gift") }
    }
}

@Composable
private fun SegmentedListItems() {
    Element(
        id = "SRF-04",
        title = "SegmentedListItem",
        note = "One group of rows. The first and last rows have rounder outer corners, and the selected row changes shape.",
    ) {
        val methods = listOf(
            Triple("Standard delivery", "3 to 5 working days", Res.drawable.ic_local_shipping),
            Triple("Express delivery", "Next working day", Res.drawable.ic_send),
            Triple("Pick up in store", "Ready in 2 hours", Res.drawable.ic_store),
            Triple("Parcel locker", "Open all day", Res.drawable.ic_lock),
        )
        var selected by rememberSaveable { mutableIntStateOf(0) }
        // The default row color is the page color, so the rows would not show as segments here.
        val colors = ListItemDefaults.colors(containerColor = MaterialTheme.colorScheme.surfaceContainer)
        Column(verticalArrangement = Arrangement.spacedBy(ListItemDefaults.SegmentedGap)) {
            methods.forEachIndexed { index, (title, detail, icon) ->
                SegmentedListItem(
                    selected = selected == index,
                    onClick = { selected = index },
                    shapes = ListItemDefaults.segmentedShapes(index = index, count = methods.size),
                    modifier = Modifier.testTag("SRF-04-item-$index"),
                    colors = colors,
                    leadingContent = { Icon(painter = painterResource(icon), contentDescription = null) },
                    supportingContent = { Text(text = detail) },
                ) { Text(text = title) }
            }
        }
        Caption(text = "Selected: ${methods[selected].first}")
    }
}

@Composable
private fun Dividers() {
    Element(id = "SRF-05", title = "HorizontalDivider, VerticalDivider") {
        val accent = MaterialTheme.colorScheme.tertiary
        Caption(text = "Horizontal: the default hairline, then 4 dp in a color")
        Text(text = "Subtotal")
        HorizontalDivider(modifier = Modifier.padding(vertical = 8.dp))
        Text(text = "Delivery")
        HorizontalDivider(modifier = Modifier.padding(vertical = 8.dp), thickness = 4.dp, color = accent)
        Text(text = "Total")

        Caption(text = "Vertical: the default hairline, then 4 dp in a color")
        Row(
            modifier = Modifier.height(IntrinsicSize.Min),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(text = "Orders", modifier = Modifier.padding(vertical = 12.dp))
            VerticalDivider(modifier = Modifier.padding(horizontal = 16.dp))
            Text(text = "Returns")
            VerticalDivider(modifier = Modifier.padding(horizontal = 16.dp), thickness = 4.dp, color = accent)
            Text(text = "Help")
        }
    }
}

@Suppress("DEPRECATION") // Divider is deprecated; it is shown on purpose (decision 2).
@Composable
private fun DeprecatedDivider() {
    Element(
        id = "SRF-06",
        title = "Divider (deprecated)",
        note = "Renamed to HorizontalDivider, but older apps still use it.",
    ) {
        Text(text = "Above the divider")
        Divider(modifier = Modifier.padding(vertical = 8.dp))
        Text(text = "Below the divider")
    }
}

@Composable
private fun Badges() {
    Element(
        id = "SRF-07",
        title = "Badge, BadgedBox",
        note = "A dot and two numbers over icons, then two badges on their own.",
    ) {
        Row(
            modifier = Modifier.padding(top = 8.dp),
            horizontalArrangement = Arrangement.spacedBy(32.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            BadgedBox(badge = { Badge(modifier = Modifier.testTag("SRF-07-dot")) }) {
                Icon(painter = painterResource(Res.drawable.ic_notifications), contentDescription = "Notifications, new")
            }
            BadgedBox(badge = { Badge(modifier = Modifier.testTag("SRF-07-number")) { Text(text = "3") } }) {
                Icon(painter = painterResource(Res.drawable.ic_shopping_bag), contentDescription = "Bag, 3 items")
            }
            BadgedBox(badge = { Badge { Text(text = "99+") } }) {
                Icon(painter = painterResource(Res.drawable.ic_mail), contentDescription = "Messages, more than 99")
            }
            Badge { Text(text = "NEW") }
            Badge(
                containerColor = MaterialTheme.colorScheme.primary,
                contentColor = MaterialTheme.colorScheme.onPrimary,
            ) { Text(text = "12") }
        }
    }
}

/** A ring drawn into a bitmap, so SRF-08 has an icon that is pixels and not a vector. */
private fun ringBitmap(): ImageBitmap {
    val size = 96
    val image = ImageBitmap(size, size)
    val canvas = Canvas(image)
    val paint = Paint().apply { color = Color.Black }
    canvas.drawCircle(center = Offset(size / 2f, size / 2f), radius = 44f, paint = paint)
    paint.blendMode = BlendMode.Clear
    canvas.drawCircle(center = Offset(size / 2f, size / 2f), radius = 22f, paint = paint)
    return image
}

@Composable
private fun Icons() {
    Element(
        id = "SRF-08",
        title = "Icon",
        note = "Icons carry no text. Each one here has a content description.",
    ) {
        val spacing = Arrangement.spacedBy(24.dp)
        val bitmap = remember { ringBitmap() }

        Caption(text = "Three sources: a vector, a painter and a bitmap")
        Row(horizontalArrangement = spacing) {
            Icon(
                imageVector = vectorResource(Res.drawable.ic_star),
                contentDescription = "Star, from a vector",
                modifier = Modifier.testTag("SRF-08-vector"),
            )
            Icon(
                painter = painterResource(Res.drawable.ic_favorite),
                contentDescription = "Heart, from a painter",
                modifier = Modifier.testTag("SRF-08-painter"),
            )
            Icon(
                bitmap = bitmap,
                contentDescription = "Ring, from a bitmap",
                modifier = Modifier
                    .size(24.dp)
                    .testTag("SRF-08-bitmap"),
            )
        }

        Caption(text = "Tint: the content color, three theme colors, and a parent's color")
        Row(horizontalArrangement = spacing, verticalAlignment = Alignment.CenterVertically) {
            val heart = painterResource(Res.drawable.ic_favorite)
            Icon(painter = heart, contentDescription = "Heart, default tint")
            Icon(painter = heart, contentDescription = "Heart, tertiary", tint = MaterialTheme.colorScheme.tertiary)
            Icon(painter = heart, contentDescription = "Heart, error", tint = MaterialTheme.colorScheme.error)
            Icon(painter = heart, contentDescription = "Heart, outline", tint = MaterialTheme.colorScheme.outline)
            Surface(color = MaterialTheme.colorScheme.primary, shape = CircleShape) {
                Icon(painter = heart, contentDescription = "Heart, on primary", modifier = Modifier.padding(8.dp))
            }
        }

        Caption(text = "Sizes: 16, 24, 40 and 64 dp")
        Row(horizontalArrangement = spacing, verticalAlignment = Alignment.Bottom) {
            listOf(16, 24, 40, 64).forEach { size ->
                Icon(
                    painter = painterResource(Res.drawable.ic_shopping_bag),
                    contentDescription = "Bag, $size dp",
                    modifier = Modifier.size(size.dp),
                )
            }
        }
    }
}

@Composable
private fun Labels() {
    Element(
        id = "SRF-09",
        title = "Label",
        note = "A label attached to a slider thumb. The first one shows while you drag; the second is always shown.",
    ) {
        val quantity = rememberSliderState(value = 40f, trackRange = 0f..100f)
        val quantitySource = remember { MutableInteractionSource() }
        Caption(text = "Shown while dragging")
        Slider(
            state = quantity,
            onValueChange = { quantity.value = it },
            modifier = Modifier
                .systemGestureExclusion()
                .testTag("SRF-09-on-drag"),
            interactionSource = quantitySource,
            thumb = {
                Label(
                    label = {
                        PlainTooltip(modifier = Modifier.sizeIn(minWidth = 45.dp, minHeight = 25.dp).wrapContentWidth()) {
                            Text(text = "${quantity.value.roundToInt()}")
                        }
                    },
                    interactionSource = quantitySource,
                ) {
                    SliderDefaults.Thumb(interactionSource = quantitySource)
                }
            },
        )

        val discount = rememberSliderState(value = 25f, trackRange = 0f..50f)
        val discountSource = remember { MutableInteractionSource() }
        // A label is drawn in its own popup window, which the page does not clip. Left alone, a
        // persistent label stays at the screen edge after its slider has scrolled away, so it is
        // only shown while the slider and the room above it are fully on screen.
        var onScreen by remember { mutableStateOf(false) }
        Caption(text = "Always shown")
        Column(
            modifier = Modifier.onGloballyPositioned { coordinates ->
                onScreen = coordinates.boundsInWindow().height >= coordinates.size.height
            },
        ) {
            Spacer(Modifier.height(28.dp))
            Slider(
                state = discount,
                onValueChange = { discount.value = it },
                modifier = Modifier
                    .systemGestureExclusion()
                    .testTag("SRF-09-persistent"),
                interactionSource = discountSource,
                thumb = {
                    if (onScreen) {
                        Label(
                            label = {
                                PlainTooltip(
                                    modifier = Modifier.sizeIn(minWidth = 45.dp, minHeight = 25.dp).wrapContentWidth(),
                                ) {
                                    Text(text = "${discount.value.roundToInt()}% off")
                                }
                            },
                            interactionSource = discountSource,
                            isPersistent = true,
                        ) {
                            SliderDefaults.Thumb(interactionSource = discountSource)
                        }
                    } else {
                        SliderDefaults.Thumb(interactionSource = discountSource)
                    }
                },
            )
        }
    }
}
