package com.example.rrmobile.compose.catalog.unstructured

import android.view.LayoutInflater
import android.widget.TextView
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Card
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.compose.ui.viewinterop.AndroidViewBinding
import androidx.fragment.compose.AndroidFragment
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.SectionPage
import com.example.rrmobile.compose.catalog.components.outlined
import com.example.rrmobile.compose.databinding.PlcBindingCardBinding

/**
 * Catalog section PLC: content with no structure. Rows PLC-01 to PLC-10.
 *
 * Everything here draws itself where Compose cannot see: classic Views, a web page, a map, video,
 * the camera, and two libraries. Decision 0016 makes each a placeholder, and decision 0008 keeps
 * Android Views out of the first version, so a View inside Compose is a placeholder too. The web
 * views are the exception: the SDK records their pages with rrweb (feature 004), a bundled page in
 * PLC-03 and a real website in PLC-10. Two
 * libraries draw on a Compose Canvas instead. Lottie (PLC-07) draws paths there, which are recorded
 * as a drawing made in code (feature 003). Vico (PLC-08) paints its bars into a bitmap first, which
 * is never recorded, so its chart is a placeholder too.
 *
 * Nothing on the page moves or uses the camera until it is asked to. Classic Views take their
 * text colors from the Compose theme, because the window's own theme is always light.
 *
 * The Views (PLC-01, PLC-02 and PLC-09) are here. The web page, the map, the video, the camera,
 * Lottie and the charts (PLC-03 to PLC-08) are in MediaAndLibraries.kt, and the real website
 * (PLC-10) and its screen are in RealWebsite.kt.
 */
@Composable
fun UnstructuredSectionScreen(onBack: () -> Unit, onOpenSettings: () -> Unit, onOpenWebsite: () -> Unit) {
    SectionPage(title = "Content with no structure", tag = "PLC", onBack = onBack, onOpenSettings = onOpenSettings) {
        AndroidViews()
        HorizontalDivider()
        BindingAndFragment()
        HorizontalDivider()
        WebPage()
        HorizontalDivider()
        MapWithPins()
        HorizontalDivider()
        Video()
        HorizontalDivider()
        Camera()
        HorizontalDivider()
        Lottie()
        HorizontalDivider()
        Charts()
        HorizontalDivider()
        ComposeInsideAView()
        HorizontalDivider()
        RealWebsite(onOpen = onOpenWebsite)
    }
}

@Composable
private fun AndroidViews() {
    Element(
        id = "PLC-01",
        title = "AndroidView",
        note = "Two classic Views in a Compose screen: a TextView, and a custom View that draws five " +
            "circles on its own Canvas. A tap on the circles moves their colors along.",
    ) {
        val text = MaterialTheme.colorScheme.onSurface.toArgb()
        Caption(text = "TextView")
        AndroidView(
            factory = { context ->
                TextView(context).apply {
                    textSize = 16f
                    setText("A TextView: text laid out and drawn by the View system, not by Compose.")
                }
            },
            update = { it.setTextColor(text) },
            modifier = Modifier
                .fillMaxWidth()
                .testTag("PLC-01-text-view"),
        )
        Caption(text = "A custom View")
        val colors = with(MaterialTheme.colorScheme) {
            intArrayOf(primary.toArgb(), tertiary.toArgb(), secondary.toArgb(), error.toArgb(), outline.toArgb())
        }
        AndroidView(
            factory = { context -> CirclesView(context) },
            update = { it.colors = colors },
            modifier = Modifier
                .fillMaxWidth()
                .height(64.dp)
                .testTag("PLC-01-custom-view"),
        )
    }
}

@Composable
private fun BindingAndFragment() {
    Element(
        id = "PLC-02",
        title = "AndroidViewBinding and AndroidFragment",
        note = "An XML layout inflated by its view binding class, and a fragment with a view of its own.",
    ) {
        val text = MaterialTheme.colorScheme.onSurface.toArgb()
        val muted = MaterialTheme.colorScheme.onSurfaceVariant.toArgb()
        var count by rememberSaveable { mutableIntStateOf(0) }
        Caption(text = "AndroidViewBinding")
        AndroidViewBinding(
            factory = PlcBindingCardBinding::inflate,
            modifier = Modifier
                .fillMaxWidth()
                .outlined()
                .testTag("PLC-02-binding"),
        ) {
            title.setTextColor(text)
            body.setTextColor(muted)
            countButton.text = if (count == 0) "Count" else "Counted $count"
            countButton.setOnClickListener { count += 1 }
        }
        Caption(text = "AndroidFragment")
        AndroidFragment<CounterFragment>(
            modifier = Modifier
                .fillMaxWidth()
                .outlined()
                .testTag("PLC-02-fragment"),
        ) { fragment ->
            fragment.setTextColor(text)
        }
    }
}

@Composable
private fun ComposeInsideAView() {
    Element(
        id = "PLC-09",
        title = "ComposeView in an XML layout",
        note = "Compose inside a View inside Compose: an XML layout, inflated with AndroidView, holds " +
            "a ComposeView with a Material card and a button. The theme reaches the inner Compose.",
    ) {
        val text = MaterialTheme.colorScheme.onSurface.toArgb()
        var taps by rememberSaveable { mutableIntStateOf(0) }
        AndroidView(
            factory = { context ->
                LayoutInflater.from(context).inflate(R.layout.plc_compose_host, null, false).apply {
                    findViewById<ComposeView>(R.id.compose_view).setContent {
                        Card(modifier = Modifier.fillMaxWidth()) {
                            Text(
                                text = "Compose content found under a View parent",
                                modifier = Modifier.padding(start = 16.dp, top = 16.dp, end = 16.dp),
                                style = MaterialTheme.typography.titleSmall,
                            )
                            FilledTonalButton(
                                onClick = { taps += 1 },
                                modifier = Modifier
                                    .padding(16.dp)
                                    .testTag("PLC-09-button"),
                            ) {
                                Text(text = if (taps == 0) "Tap me" else "Tapped $taps")
                            }
                        }
                    }
                }
            },
            update = { view -> view.findViewById<TextView>(R.id.heading).setTextColor(text) },
            modifier = Modifier
                .fillMaxWidth()
                .outlined()
                .testTag("PLC-09-host"),
        )
        Spacer(Modifier.height(4.dp))
    }
}
