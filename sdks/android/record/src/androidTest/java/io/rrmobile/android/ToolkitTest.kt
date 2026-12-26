package io.rrmobile.android

import android.view.View
import android.widget.FrameLayout
import android.widget.TextView
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.viewinterop.AndroidView
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import android.graphics.Color as AndroidColor

/**
 * The meta event's `toolkit`: which toolkits the reading recorded whose tree is in the full
 * snapshot beside it. `views` with no Compose tree, `compose` with one and nothing that a view
 * shows itself, `compose+views` with both.
 */
@RunWith(AndroidJUnit4::class)
class ToolkitTest : ViewsRecorderTest() {
    private fun toolkit(meta: Event = events[0]): Any? {
        assertEquals(4, meta.type)
        return (meta.data["rrmobile"] as Map<*, *>)["toolkit"]
    }

    @Test
    fun aScreenOfViews() {
        showView { context -> column(context, text(context, "label", "Views")) }
        recorded("toolkit-views")
        assertEquals("views", toolkit())
    }

    @Test
    fun aScreenOfCompose() {
        show { BasicText("Compose", Modifier.testTag("label")) }
        record()
        // The window around the composables has a background, and that is no content of a view.
        assertEquals("compose", toolkit())
    }

    @Test
    fun composeInsideAViewThatShowsOnlyABackground() {
        showView { context ->
            FrameLayout(context).also {
                it.setBackgroundColor(AndroidColor.WHITE)
                it.addView(ComposeView(context).apply { setContent { BasicText("Compose", Modifier.testTag("label")) } })
            }
        }
        rule.waitForIdle()
        val all = recorded("toolkit-compose-in-box")
        assertEquals("Compose", all.tagged("label")["text"])
        assertEquals("compose", toolkit())
    }

    @Test
    fun composeBesideAViewWithContent() {
        showView { context ->
            column(
                context,
                text(context, "native", "A view's text"),
                ComposeView(context).apply { setContent { BasicText("Compose", Modifier.testTag("label")) } },
            )
        }
        rule.waitForIdle()
        recorded("toolkit-both")
        assertEquals("compose+views", toolkit())
    }

    @Test
    fun aViewInsideCompose() {
        show {
            BasicText("Compose", Modifier.testTag("label"))
            AndroidView({ context -> TextView(context).apply { text = "A view's text" } })
        }
        record()
        assertEquals("compose+views", toolkit())
    }

    @Test
    fun anEmptyViewInsideComposeIsNoContent() {
        show {
            BasicText("Compose", Modifier.testTag("label"))
            AndroidView({ context -> View(context).apply { setBackgroundColor(AndroidColor.RED) } })
        }
        record()
        assertEquals("compose", toolkit())
    }

    @Test
    fun theToolkitIsThatOfTheSnapshotItComesWith() {
        var count by mutableIntStateOf(0)
        show { BasicText("Count $count", Modifier.testTag("count")) }
        record(RecordOptions { checkoutEveryNth = 2 })
        assertEquals("compose", toolkit())

        // The app shows a screen of views instead. The next full snapshot says so.
        val label = text(themed(), "label", "Views")
        val content = column(themed(), label)
        rule.runOnUiThread { rule.activity.setContentView(content) }
        drawn(content)
        again("toolkit-changed")
        val metas = events.filter { it.type == 4 }
        assertEquals("views", toolkit(metas.last()))
        // Every meta event stands right before its snapshot.
        for (meta in metas) assertEquals(2, events[events.indexOf(meta) + 1].type)

        // A checkout that the recorder writes by itself carries the toolkit of the tree it holds.
        val mark = events.size
        rule.runOnUiThread {
            content.addView(ComposeView(themed()).apply { setContent { BasicText("Compose", Modifier.testTag("composed")) } })
        }
        settle()
        onUi(content) { label.text = "Views still" }
        settle()
        onUi(content) { label.text = "Views again" }
        waitFor("a checkout") { since(mark).any { it.type == 4 } }
        settle()
        val checkout = since(mark).last { it.type == 4 }
        assertEquals("compose+views", toolkit(checkout))
        assertEquals("Compose", latestSnapshot().tagged("composed")["text"])
        assertEquals(emptyList<Throwable>(), errors.toList())
    }
}
