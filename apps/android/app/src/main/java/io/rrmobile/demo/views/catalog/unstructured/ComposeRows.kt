package io.rrmobile.demo.views.catalog.unstructured

import android.content.Context
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Card
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.ViewCompositionStrategy
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.graphics.ColorUtils
import androidx.fragment.app.Fragment
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatPlcBinding
import io.rrmobile.demo.ui.theme.AppShapes
import io.rrmobile.demo.ui.theme.AppTypography
import io.rrmobile.demo.views.ui.themeColor
import com.google.android.material.R as MaterialR

/**
 * The colors of the screen's View theme as a Compose color scheme, so Compose inside a View
 * screen follows its theme: light or dark, the app's colors or the wallpaper's.
 */
internal fun viewsColorScheme(context: Context): ColorScheme {
    fun color(attr: Int) = Color(context.themeColor(attr))
    val dark = ColorUtils.calculateLuminance(context.themeColor(android.R.attr.colorBackground)) < 0.5
    val base = if (dark) darkColorScheme() else lightColorScheme()
    return base.copy(
        primary = color(androidx.appcompat.R.attr.colorPrimary),
        onPrimary = color(MaterialR.attr.colorOnPrimary),
        primaryContainer = color(MaterialR.attr.colorPrimaryContainer),
        onPrimaryContainer = color(MaterialR.attr.colorOnPrimaryContainer),
        secondary = color(MaterialR.attr.colorSecondary),
        onSecondary = color(MaterialR.attr.colorOnSecondary),
        secondaryContainer = color(MaterialR.attr.colorSecondaryContainer),
        onSecondaryContainer = color(MaterialR.attr.colorOnSecondaryContainer),
        tertiary = color(MaterialR.attr.colorTertiary),
        onTertiary = color(MaterialR.attr.colorOnTertiary),
        tertiaryContainer = color(MaterialR.attr.colorTertiaryContainer),
        onTertiaryContainer = color(MaterialR.attr.colorOnTertiaryContainer),
        error = color(androidx.appcompat.R.attr.colorError),
        onError = color(MaterialR.attr.colorOnError),
        background = color(android.R.attr.colorBackground),
        onBackground = color(MaterialR.attr.colorOnBackground),
        surface = color(MaterialR.attr.colorSurface),
        onSurface = color(MaterialR.attr.colorOnSurface),
        surfaceVariant = color(MaterialR.attr.colorSurfaceVariant),
        onSurfaceVariant = color(MaterialR.attr.colorOnSurfaceVariant),
        outline = color(MaterialR.attr.colorOutline),
        outlineVariant = color(MaterialR.attr.colorOutlineVariant),
        surfaceContainerLowest = color(MaterialR.attr.colorSurfaceContainerLowest),
        surfaceContainerLow = color(MaterialR.attr.colorSurfaceContainerLow),
        surfaceContainer = color(MaterialR.attr.colorSurfaceContainer),
        surfaceContainerHigh = color(MaterialR.attr.colorSurfaceContainerHigh),
        surfaceContainerHighest = color(MaterialR.attr.colorSurfaceContainerHighest),
    )
}

/** MaterialTheme with the colors of the View screen around it, and the app's type and shapes. */
@Composable
internal fun ViewsTheme(content: @Composable () -> Unit) {
    val context = LocalContext.current
    val colors = remember(context) { viewsColorScheme(context) }
    MaterialTheme(colorScheme = colors, typography = AppTypography, shapes = AppShapes, content = content)
}

/** PLC-01, PLC-02 and PLC-09: Compose inside the View screen. */
internal fun bindComposeRows(binding: ViewsCatPlcBinding) {
    binding.plc01.plc01Text.setContent {
        ViewsTheme {
            Text(
                text = "A Compose Text: laid out and drawn by Compose, inside a ComposeView of the XML layout.",
                style = MaterialTheme.typography.bodyLarge,
                color = MaterialTheme.colorScheme.onSurface,
            )
        }
    }
    binding.plc01.plc01Canvas.setContent { ViewsTheme { MovingCircles() } }

    val list = binding.plc02.plc02List
    list.layoutManager = LinearLayoutManager(list.context)
    list.adapter = ComposeRowsAdapter()

    binding.plc09.plc09Compose.setContent { ViewsTheme { CardWithViews() } }
}

/** PLC-01: five circles on a Compose Canvas. A tap moves their colors one place along. */
@Composable
private fun MovingCircles() {
    var shift by rememberSaveable { mutableIntStateOf(0) }
    val colors = with(MaterialTheme.colorScheme) { listOf(primary, tertiary, secondary, error, outline) }
    Canvas(
        modifier = Modifier
            .fillMaxSize()
            .semantics { contentDescription = "Five circles on a Compose Canvas, moved along $shift times" }
            .clickable { shift++ },
    ) {
        val step = size.width / 5
        val radius = minOf(step, size.height) * 0.4f
        for (index in 0 until 5) {
            drawCircle(
                color = colors[(index + shift) % colors.size],
                radius = radius,
                center = Offset(step * index + step / 2, size.height / 2),
            )
        }
    }
}

/**
 * PLC-02: ten rows, each a ComposeView with a ListItem. A holder sets its composition once and
 * gives it a new row number when it is bound again, so the composition is reused with the row.
 */
private class ComposeRowsAdapter : RecyclerView.Adapter<ComposeRowsAdapter.Holder>() {

    private var holders = 0

    class Holder(val view: ComposeView, val number: Int) : RecyclerView.ViewHolder(view) {
        var row by mutableIntStateOf(0)
    }

    override fun getItemCount(): Int = 10

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder {
        val view = LayoutInflater.from(parent.context).inflate(R.layout.views_cat_plc_02_row, parent, false) as ComposeView
        val holder = Holder(view, ++holders)
        view.setViewCompositionStrategy(ViewCompositionStrategy.DisposeOnViewTreeLifecycleDestroyed)
        view.setContent {
            ViewsTheme {
                ListItem(
                    supportingContent = { Text(text = "A Compose ListItem, in view holder ${holder.number}") },
                    leadingContent = {
                        Box(
                            modifier = Modifier
                                .size(40.dp)
                                .background(MaterialTheme.colorScheme.primaryContainer, CircleShape),
                            contentAlignment = Alignment.Center,
                        ) {
                            Text(text = "${holder.row}", color = MaterialTheme.colorScheme.onPrimaryContainer)
                        }
                    },
                ) {
                    Text(text = "Row ${holder.row}")
                }
            }
        }
        return holder
    }

    override fun onBindViewHolder(holder: Holder, position: Int) {
        holder.row = position + 1
    }
}

/** PLC-09: a Compose card that holds Views again: a MaterialTextView and a MaterialButton. */
@Composable
private fun CardWithViews() {
    var taps by rememberSaveable { mutableIntStateOf(0) }
    Card(modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(text = "A Compose Card in the ComposeView", style = MaterialTheme.typography.titleSmall)
            AndroidView(
                factory = { context -> LayoutInflater.from(context).inflate(R.layout.views_cat_plc_09_inner, null, false) },
                update = { view ->
                    val button = view.findViewById<TextView>(R.id.plc_09_button)
                    button.text = if (taps == 0) "Tap me" else "Tapped $taps"
                    button.setOnClickListener { taps++ }
                },
                modifier = Modifier.fillMaxWidth(),
            )
        }
    }
}

/**
 * PLC-02: a fragment whose whole view is a ComposeView, with a counter that survives the
 * activity being made again.
 */
class ComposeCounterFragment : Fragment() {

    override fun onCreateView(inflater: LayoutInflater, container: ViewGroup?, savedInstanceState: Bundle?): View =
        ComposeView(inflater.context).apply {
            id = R.id.plc_02_fragment_compose
            setViewCompositionStrategy(ViewCompositionStrategy.DisposeOnViewTreeLifecycleDestroyed)
            setContent { ViewsTheme { Counter() } }
        }

    @Composable
    private fun Counter() {
        var count by rememberSaveable { mutableIntStateOf(0) }
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                text = if (count == 0) "A fragment. Nothing added yet" else "A fragment. Added $count",
                modifier = Modifier.weight(1f),
                color = MaterialTheme.colorScheme.onSurface,
            )
            FilledTonalButton(onClick = { count++ }) {
                Text(text = "Add")
            }
        }
    }
}
