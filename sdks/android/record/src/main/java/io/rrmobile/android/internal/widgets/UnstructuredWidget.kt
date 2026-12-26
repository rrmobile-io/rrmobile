package io.rrmobile.android.internal.widgets

import android.view.View
import android.webkit.WebView
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.views.ViewReading
import io.rrmobile.android.internal.views.ViewTraits
import io.rrmobile.android.internal.web.WebViewRegistry

/** Content with no structure: a placeholder, or the `web` wireframe of a recorded web view (feature spec 007, rule 33). */
internal object UnstructuredWidget : Widget {
    private val whole = ViewParts().also { it.whole = true }

    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        val traits = reading.trait
        if (traits and ANY == 0) return null
        if (view is WebView && WebViewRegistry.isRecorded(view)) {
            // Its page is recorded (feature spec 004): the wireframe is the box the page is drawn in.
            reading.webViews[view] = false
            wireframe.type = Wireframe.TYPE_WEB
            return whole
        }
        wireframe.type = Wireframe.TYPE_PLACEHOLDER
        wireframe.put(
            "label",
            when {
                traits and ViewTraits.WEB != 0 -> "web"
                traits and ViewTraits.CAMERA != 0 -> "camera"
                traits and ViewTraits.MAP != 0 -> "map"
                else -> "video"
            },
        )
        return whole
    }

    private const val ANY = ViewTraits.WEB or ViewTraits.CAMERA or ViewTraits.MAP or ViewTraits.VIDEO
}
