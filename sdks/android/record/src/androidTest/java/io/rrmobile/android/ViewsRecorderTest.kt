package io.rrmobile.android

import android.content.Context
import android.view.ContextThemeWrapper
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.LinearLayout
import android.widget.TextView
import org.junit.Assert.assertEquals
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * What the tests of Android Views share (feature spec 007): a screen made of real views, shown
 * in the test's activity, and a recording of it.
 */
abstract class ViewsRecorderTest : RecorderTest() {
    protected val density: Float
        get() = application.resources.displayMetrics.density

    /** The activity with a Material theme: what a Material or an AppCompat view needs to be made. */
    protected fun themed(): Context =
        ContextThemeWrapper(rule.activity, com.google.android.material.R.style.Theme_Material3_Light_NoActionBar)

    /** Shows the view [build] makes as the activity's content, and waits until it has been drawn. */
    protected fun <T : View> showView(build: (Context) -> T): T {
        var made: T? = null
        rule.runOnUiThread {
            val view = build(themed())
            made = view
            rule.activity.setContentView(view)
        }
        val view = made!!
        drawn(view)
        return view
    }

    /** Shows a layout of the tests' own resources. */
    protected fun showLayout(layout: Int): View = showView { LayoutInflater.from(it).inflate(layout, null) }

    /** Runs [block] on the main thread and waits until the screen has been drawn again. */
    protected fun onUi(
        view: View,
        block: () -> Unit,
    ) {
        rule.runOnUiThread(block)
        drawn(view)
    }

    /** Waits until two more frames have been drawn: a view's drawables get their place when it draws. */
    protected fun drawn(view: View) {
        val latch = CountDownLatch(1)
        rule.runOnUiThread { view.postOnAnimation { view.postOnAnimation { latch.countDown() } } }
        latch.await(5, TimeUnit.SECONDS)
        rule.waitForIdle()
    }

    /** Records the screen and returns every wireframe of the first full snapshot. */
    protected fun recorded(
        name: String,
        options: RecordOptions = RecordOptions(),
    ): List<Map<*, *>> {
        record(options)
        assertEquals(emptyList<Throwable>(), errors.toList())
        log(name, events[1])
        return flatten(events[1].data["node"] as Map<*, *>)
    }

    /** Takes a full snapshot now and returns its wireframes. */
    protected fun again(name: String): List<Map<*, *>> {
        settle()
        val before = events.size
        RRMobile.takeFullSnapshot()
        waitFor("a full snapshot") { events.size > before && events.last().type == 2 }
        log(name, events.last())
        return flatten(events.last().data["node"] as Map<*, *>)
    }

    protected fun px(dp: Float): Int = Math.round(dp * density)

    /** Gives a view made in code an identifier. */
    protected fun <T : View> T.named(name: String): T = apply { rrIdentifier(name) }

    /** A column that holds [views], tagged `screen`. */
    protected fun column(
        context: Context,
        vararg views: View,
    ): LinearLayout {
        val column = LinearLayout(context)
        column.orientation = LinearLayout.VERTICAL
        column.rrIdentifier("screen")
        for (view in views) column.addView(view)
        return column
    }

    /** A plain view of one color, [width] by [height] dp. */
    protected fun box(
        context: Context,
        name: String,
        color: Int,
        width: Float = 40f,
        height: Float = 40f,
    ): View {
        val view = View(context)
        view.setBackgroundColor(color)
        view.layoutParams = ViewGroup.LayoutParams(px(width), px(height))
        return view.named(name)
    }

    protected fun text(
        context: Context,
        name: String,
        text: CharSequence,
    ): TextView {
        val view = TextView(context)
        view.text = text
        return view.named(name)
    }

    /** The wireframe that holds [child]. */
    protected fun List<Map<*, *>>.holderOf(child: Map<*, *>): Map<*, *> = single { children(it).any { c -> c["id"] == child["id"] } }

    /** The texts of every text wireframe, in order. */
    protected fun List<Map<*, *>>.texts(): List<String> = filter { it["type"] == "text" }.map { it["text"] as String }

    protected fun Map<*, *>.float(key: String): Float = (this[key] as Number).toFloat()
}
