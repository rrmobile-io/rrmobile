package io.rrmobile.android

import android.os.SystemClock
import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Checkbox
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollToIndex
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeUp
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.compose.rrIgnore
import io.rrmobile.android.compose.rrUnmask
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Batch 6: what the recorder emits when the UI changes after the first snapshot. */
@RunWith(AndroidJUnit4::class)
class ChangesTest : RecorderTest() {
    private fun Map<String, Any?>.node(): Map<*, *> = this["node"] as Map<*, *>

    @Test
    fun textAddedRemovedMovedAndRestyled() {
        var count by mutableIntStateOf(0)
        var extra by mutableStateOf(false)
        var wide by mutableStateOf(false)
        var order by mutableStateOf(listOf("a", "b", "c", "d"))
        var progress by mutableFloatStateOf(0.25f)
        show {
            BasicText("Count $count", Modifier.testTag("count"))
            if (extra) {
                Box(Modifier.testTag("extra").size(20.dp).background(Color.Red)) {
                    BasicText("inside", Modifier.testTag("inside"))
                }
            }
            Box(Modifier.testTag("box").size(if (wide) 80.dp else 40.dp).background(if (wide) Color.Blue else Color.Green))
            LinearProgressIndicator(progress = { progress }, modifier = Modifier.testTag("progress"))
            Column(Modifier.testTag("rows")) {
                for (name in order) key(name) { BasicText(name, Modifier.testTag("row_$name")) }
            }
        }
        record()
        val first = latestSnapshot()
        val screen = first.tagged("screen")["id"]
        val box = first.tagged("box")["id"]

        var mark = events.size
        rule.runOnUiThread { count = 7 }
        settle()
        var change = since(mark).incremental(0).single()
        assertEquals(listOf(mapOf("id" to first.tagged("count")["id"], "value" to "Count 7")), change.list("texts"))
        assertEquals(emptyList<Any>(), change["adds"])
        assertEquals(emptyList<Any>(), change["removes"])

        // A new view arrives with everything inside it, before the sibling drawn above it.
        mark = events.size
        rule.runOnUiThread { extra = true }
        settle()
        change = since(mark).incremental(0).single()
        val add = change.list("adds").single()
        assertEquals(screen, add["parentId"])
        assertEquals(box, add["nextId"])
        assertEquals("extra", add.node()["identifier"])
        assertEquals("inside", children(add.node()).single()["identifier"])
        // What is below it moved down.
        val moved = change.list("attributes").single { it["id"] == box }["attributes"] as Map<*, *>
        assertEquals(setOf("y"), moved.keys)
        val extraId = add.node()["id"]
        val insideId = children(add.node()).single()["id"]

        mark = events.size
        rule.runOnUiThread { wide = true }
        settle()
        change = since(mark).incremental(0).single()
        val resized = change.list("attributes").single { it["id"] == box }["attributes"] as Map<*, *>
        assertEquals(80f, resized["width"])
        assertEquals(80f, resized["height"])
        assertEquals(mapOf("backgroundColor" to "#0000ff"), resized["style"])

        // Removing a view names it alone, not what is inside it.
        mark = events.size
        rule.runOnUiThread { extra = false }
        settle()
        change = since(mark).incremental(0).single()
        assertEquals(listOf(mapOf("parentId" to screen, "id" to extraId)), change.list("removes"))
        assertTrue(change.list("removes").none { it["id"] == insideId })

        // A view that changes place among its siblings keeps its ID.
        mark = events.size
        rule.runOnUiThread { order = listOf("b", "c", "d", "a") }
        settle()
        change = since(mark).incremental(0).single()
        val a = first.tagged("row_a")["id"]
        assertEquals(listOf(a), change.list("removes").map { it["id"] })
        assertEquals(listOf(a), change.list("adds").map { it.node()["id"] })
        assertEquals(null, change.list("adds").single()["nextId"])

        // A progress value is a property of the UI, not an input.
        mark = events.size
        rule.runOnUiThread { progress = 0.75f }
        settle()
        val progressed = since(mark).incremental(0).flatMap { it.list("attributes") }.last { it["id"] == first.tagged("progress")["id"] }
        assertEquals(0.75f, (progressed["attributes"] as Map<*, *>)["value"])
        assertEquals(emptyList<Any>(), since(mark).incremental(5))

        assertReplayMatches("changes")
        // Nothing changes on screen: nothing is emitted.
        mark = events.size
        Thread.sleep(500)
        assertEquals(emptyList<Event>(), since(mark).filter { it.data["source"] != 2 && it.data["source"] != 6 })
    }

    /** A text is read again whenever the UI changes. What was kept from the first reading has to hold its color. */
    @Test
    fun aTextKeepsItsColorWhenItIsReadAgain() {
        var count by mutableIntStateOf(0)
        show {
            BasicText("Count $count", Modifier.testTag("count"))
            BasicText("Styled", Modifier.testTag("styled"), style = TextStyle(color = Color.Red))
            Text("Material", Modifier.testTag("material"), color = Color.Blue)
        }
        record()
        val first = latestSnapshot()
        assertEquals("#ff0000", first.tagged("styled").style()["color"])
        assertEquals("#0000ff", first.tagged("material").style()["color"])

        val mark = events.size
        rule.runOnUiThread { count = 1 }
        settle()
        val changes = since(mark).incremental(0)
        assertEquals(listOf(mapOf("id" to first.tagged("count")["id"], "value" to "Count 1")), changes.flatMap { it.list("texts") })
        assertEquals(emptyList<Any>(), changes.flatMap { it.list("attributes") })

        rule.runOnUiThread { RRMobile.takeFullSnapshot() }
        settle()
        val second = latestSnapshot()
        assertEquals("#ff0000", second.tagged("styled").style()["color"])
        assertEquals("#0000ff", second.tagged("material").style()["color"])
    }

    @Suppress("DEPRECATION")
    @Test
    fun typingTogglingAndSlidingAreInputEvents() {
        var checked by mutableStateOf(false)
        var slider by mutableFloatStateOf(0f)
        show {
            BasicTextField(rememberTextFieldState(), Modifier.testTag("masked").width(200.dp))
            BasicTextField(rememberTextFieldState(), Modifier.testTag("open").width(200.dp).rrUnmask())
            BasicTextField(
                rememberTextFieldState(),
                Modifier
                    .testTag("quiet")
                    .width(200.dp)
                    .rrIgnore()
                    .rrUnmask(),
            )
            Checkbox(checked, { checked = it }, Modifier.testTag("check"))
            Slider(slider, { slider = it }, Modifier.testTag("slider"))
        }
        record()
        val first = latestSnapshot()

        fun id(tag: String) = first.tagged(tag)["id"]
        val mark = events.size

        rule.onNodeWithTag("masked").performTextInput("secret")
        settle()
        assertEquals(
            mapOf("source" to 5, "id" to id("masked"), "text" to "******", "isChecked" to false),
            since(mark).incremental(5).last(),
        )

        rule.onNodeWithTag("open").performTextInput("hello")
        settle()
        assertEquals(mapOf("source" to 5, "id" to id("open"), "text" to "hello", "isChecked" to false), since(mark).incremental(5).last())

        // An ignored input is recorded, its changes are not.
        rule.onNodeWithTag("quiet").performTextInput("private")
        settle()
        assertTrue(since(mark).incremental(5).none { it["id"] == id("quiet") })

        rule.onNodeWithTag("check").performClick()
        settle()
        assertEquals(mapOf("source" to 5, "id" to id("check"), "text" to "", "isChecked" to true), since(mark).incremental(5).last())

        rule.onNodeWithTag("slider").performSemanticsAction(SemanticsActions.SetProgress) { it(0.5f) }
        settle()
        assertEquals(mapOf("source" to 5, "id" to id("slider"), "text" to "0.5", "isChecked" to false), since(mark).incremental(5).last())

        // No real value of a masked input in any event.
        assertTrue(events.none { it.toJson().contains("secret") })
        assertTrue(since(mark).none { it.toJson().contains("private") })
        assertReplayMatches("inputs", unrecorded = setOf(id("quiet")))
        assertEquals("private", latestSnapshot().tagged("quiet")["value"])
    }

    @Test
    fun scrollingIsAScrollEventAndTheContentDoesNotMove() {
        val state = ScrollState(0)
        show {
            Column(Modifier.testTag("scroller").height(200.dp).verticalScroll(state)) {
                repeat(60) { BasicText("Row $it", Modifier.height(40.dp)) }
            }
        }
        record()
        val scroller = latestSnapshot().single { it.containsKey("scrollY") }
        assertEquals(0f, scroller["scrollY"])
        val mark = events.size

        // Scrolls a little every 40 ms for 0.8 s of real time, the way a finger would.
        repeat(20) {
            rule.runOnUiThread { state.dispatchRawDelta(50f) }
            Thread.sleep(40)
        }
        settle()
        val recorded = since(mark)
        val scrolls = recorded.filter { it.type == 3 && it.data["source"] == 3 }
        assertTrue("scroll events: ${scrolls.size}", scrolls.size >= 3)
        assertTrue(scrolls.all { it.data["id"] == scroller["id"] && it.data["x"] == 0f })
        val positions = scrolls.map { it.data["y"] as Float }
        assertEquals(positions.sorted(), positions)
        // The last event says where the view came to rest.
        assertEquals(state.value / rule.activity.resources.displayMetrics.density, positions.last(), 0.06f)
        assertTrue("scroll events: ${scrolls.size}", scrolls.size <= 10)
        // sampling.scroll: at most one event per 100 ms for one scrolling view.
        scrolls.zipWithNext { before, after -> assertTrue(after.timestamp - before.timestamp >= 100) }
        // The rows are placed in the content, which did not change.
        assertEquals(emptyList<Any>(), recorded.incremental(0))
        assertReplayMatches("scroll")
    }

    @Test
    fun aLazyListIsRecordedByWhatComesAndGoes() {
        show {
            LazyColumn(Modifier.testTag("list").height(200.dp)) {
                items(200) { BasicText("Item $it", Modifier.height(40.dp).testTag("item_$it")) }
            }
        }
        record()
        val first = latestSnapshot()
        assertTrue(first.none { it.containsKey("scrollY") })
        val mark = events.size

        rule.onNodeWithTag("list").performScrollToIndex(100)
        settle()
        val jump = since(mark).incremental(0)
        assertTrue(jump.flatMap { it.list("adds") }.any { it.node()["identifier"] == "item_100" })
        assertTrue(jump.flatMap { it.list("removes") }.any { it["id"] == first.tagged("item_0")["id"] })
        assertReplayMatches("lazy jump")

        rule.onNodeWithTag("list").performTouchInput { swipeUp(durationMillis = 600) }
        settle()
        assertEquals(emptyList<Any>(), since(mark).incremental(3))
        assertReplayMatches("lazy swipe")
        assertTrue(latestSnapshot().none { it["identifier"] == "item_100" })
    }

    @Suppress("DEPRECATION")
    @Test
    fun samplingHoldsBackChangesAndInputs() {
        var count by mutableIntStateOf(0)
        var slider by mutableFloatStateOf(0f)
        var checked by mutableStateOf(false)
        show {
            BasicText("Count $count", Modifier.testTag("count"))
            BasicTextField(rememberTextFieldState(), Modifier.testTag("field").width(200.dp))
            BasicTextField(rememberTextFieldState(), Modifier.testTag("other").width(200.dp))
            Checkbox(checked, { checked = it }, Modifier.testTag("check"))
            Slider(slider, { slider = it }, Modifier.testTag("slider"))
        }
        record(
            RecordOptions {
                maskAllInputs = false
                sampling =
                    Sampling {
                        mutation = 400
                        input = InputSampling.Last
                    }
            },
        )
        val first = latestSnapshot()

        fun id(tag: String) = first.tagged(tag)["id"]

        // Ten changes in less than half a second are read once or twice, not ten times.
        var mark = events.size
        repeat(10) {
            rule.runOnUiThread { count++ }
            rule.waitForIdle()
            Thread.sleep(30)
        }
        settle(600)
        val changes = since(mark).incremental(0)
        assertTrue("UI changes: ${changes.size}", changes.size in 1..3)
        assertEquals("Count 10", changes.last().list("texts").single()["value"])

        // With input sampling set to last, typing says nothing until the input loses focus.
        mark = events.size
        rule.onNodeWithTag("field").performTextInput("a")
        settle(500)
        rule.onNodeWithTag("field").performTextInput("b")
        settle(500)
        assertEquals(emptyList<Any>(), since(mark).incremental(5))
        rule.onNodeWithTag("other").performClick()
        settle(500)
        val after = since(mark).filter { it.type == 3 }.map { it.data }
        val typed = after.single { it["source"] == 5 }
        assertEquals("ab", typed["text"])
        assertEquals(id("field"), typed["id"])
        val blur = after.indexOfFirst { it["source"] == 2 && it["type"] == 6 && it["id"] == id("field") }
        assertTrue("the value comes before the blur", blur > after.indexOf(typed))

        // A control says its new value at once; a slider when it has stopped moving.
        mark = events.size
        rule.onNodeWithTag("check").performClick()
        for (value in listOf(0.2f, 0.4f, 0.6f)) {
            rule.onNodeWithTag("slider").performSemanticsAction(SemanticsActions.SetProgress) { it(value) }
            rule.waitForIdle()
        }
        settle(900)
        val inputs = since(mark).incremental(5)
        assertEquals(listOf(id("check") to "", id("slider") to "0.6"), inputs.map { it["id"] to it["text"] })
        assertReplayMatches("sampling")
    }

    @Test
    fun movingProgressIndicatorHoldsAStillFrame() {
        var phase by mutableFloatStateOf(0f)
        var amount by mutableStateOf<Float?>(null)
        show {
            Box(
                Modifier
                    .testTag("moving")
                    .size(48.dp)
                    .semantics {
                        progressBarRangeInfo = amount?.let { ProgressBarRangeInfo(it, 0f..1f) } ?: ProgressBarRangeInfo.Indeterminate
                    }.drawBehind { drawArc(Color.Blue, phase, 90f, false, style = Stroke(4.dp.toPx())) },
            )
        }

        // The app turns the arc on every frame, and its value stays the same.
        fun turn() {
            rule.runOnUiThread { phase += 12f }
            rule.waitForIdle()
            Thread.sleep(16)
        }

        fun turnUntil(
            ms: Long,
            done: () -> Boolean,
        ): Boolean {
            val end = SystemClock.uptimeMillis() + ms
            while (SystemClock.uptimeMillis() < end) {
                turn()
                if (done()) return true
            }
            return false
        }
        repeat(5) { turn() }
        record()
        val snapshot = events[1]
        val indicator = latestSnapshot().tagged("moving")
        assertEquals("progress", indicator["type"])
        val drawing = flatten(indicator).single { it["type"] == "image" }["id"]

        fun changes(
            from: Int,
            id: Any?,
        ) = events
            .toList()
            .drop(from)
            .filter { e -> e.type == 3 && e.data["source"] == 0 && e.data.list("attributes").any { it["id"] == id } }

        // What it holds is read once more a second after it appeared, and then held.
        assertTrue("read again", turnUntil(6000) { changes(2, drawing).isNotEmpty() })
        assertTrue(changes(2, drawing).single().timestamp - snapshot.timestamp >= 900)
        turnUntil(1500) { false }
        settle()
        assertEquals(1, changes(2, drawing).size)
        assertTrue(since(2).incremental(0).flatMap { it.list("adds") + it.list("removes") }.isEmpty())

        // A new value is read at once, with what it draws then.
        val mark = events.size
        rule.runOnUiThread { amount = 0.5f }
        assertTrue("the new value", turnUntil(3000) { changes(mark, indicator["id"]).isNotEmpty() })
        val changed = since(mark).incremental(0).flatMap { it.list("attributes") }
        assertEquals(0.5f, (changed.first { it["id"] == indicator["id"] }["attributes"] as Map<*, *>)["value"])
        assertTrue((changed.first { it["id"] == drawing }["attributes"] as Map<*, *>).containsKey("vector"))
    }
}
