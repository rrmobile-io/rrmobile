package io.rrmobile.android

import android.util.Log
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Checkbox
import androidx.compose.material3.Text
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.painter.ColorPainter
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.Masker
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.TreeWalker
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.events.Differ
import io.rrmobile.android.internal.recorder.WindowRoots
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Batch 8: what recording costs on a busy screen. It asserts little; it writes its numbers to
 * logcat under the tag `rrmobile-measure`. The test build is not optimised, so the times are an
 * upper bound for a release build.
 */
@RunWith(AndroidJUnit4::class)
class MeasureTest : RecorderTest() {
    private fun say(line: String) = Log.i("rrmobile-measure", line)

    private fun median(values: List<Double>) = values.sorted()[values.size / 2]

    private fun high(values: List<Double>) = values.sorted()[values.size * 95 / 100]

    private fun count(wireframe: Wireframe): Int = 1 + (wireframe.children?.sumOf { count(it) } ?: 0)

    private fun usedHeap(): Long {
        repeat(3) {
            Runtime.getRuntime().gc()
            Thread.sleep(60)
        }
        return Runtime.getRuntime().totalMemory() - Runtime.getRuntime().freeMemory()
    }

    @Test
    fun aFeedOfCards() {
        val state = LazyListState()
        show {
            LazyColumn(Modifier.testTag("feed"), state) {
                items(2000) { index ->
                    Row(
                        Modifier
                            .fillMaxWidth()
                            .padding(8.dp)
                            .clip(RoundedCornerShape(12.dp))
                            .background(Color(0xFFEFEFEF))
                            .padding(8.dp),
                    ) {
                        Image(ColorPainter(Color.Gray), "Picture $index", Modifier.size(48.dp).clip(RoundedCornerShape(8.dp)))
                        Column(Modifier.padding(start = 8.dp).weight(1f)) {
                            Text("Card number $index", Modifier.testTag("title_$index"))
                            Text("A second line of text that says a little more about card $index")
                        }
                        Checkbox(index % 2 == 0, {})
                    }
                }
            }
        }
        val density = rule.activity.resources.displayMetrics.density
        val options = RecordOptions()
        val walker = TreeWalker(IdRegistry(), density, PrivacyRules(options) { throw it })
        val masker = Masker(options) { throw it }

        // The main thread's part: reading the whole UI once.
        val walks = ArrayList<Double>()
        var tree: Wireframe? = null
        repeat(250) { round ->
            rule.runOnUiThread {
                val windows = WindowRoots.list()
                val start = System.nanoTime()
                tree = walker.walk(windows, windows.first())
                if (round >= 50) walks += (System.nanoTime() - start) / 1e6
            }
        }
        val read = tree ?: throw AssertionError("nothing was read")
        val wireframes = count(read)

        // The background thread's part: masking, and comparing with the reading before.
        val masks = ArrayList<Double>()
        val diffs = ArrayList<Double>()
        var before = masker.node(read)
        repeat(250) { round ->
            rule.runOnUiThread {
                state.dispatchRawDelta(40f)
            }
            rule.waitForIdle()
            rule.runOnUiThread { tree = walker.walk(WindowRoots.list(), WindowRoots.list().first()) }
            var start = System.nanoTime()
            val node = masker.node(tree!!)
            if (round >= 50) masks += (System.nanoTime() - start) / 1e6
            start = System.nanoTime()
            Differ.diff(before, node)
            if (round >= 50) diffs += (System.nanoTime() - start) / 1e6
            before = node
        }
        say("screen: $wireframes wireframes")
        say("read on the main thread: median %.2f ms, 95th %.2f ms".format(median(walks), high(walks)))
        say("mask on the background thread: median %.2f ms, 95th %.2f ms".format(median(masks), high(masks)))
        say("compare on the background thread: median %.2f ms, 95th %.2f ms".format(median(diffs), high(diffs)))

        // A real recording: the first snapshot, five seconds of steady scrolling, then three of rest.
        val heapBefore = usedHeap()
        record()
        val heapRecording = usedHeap()
        say("first snapshot: ${events[1].toJson().length} bytes of JSON for ${latestSnapshot().size} wireframes")
        say("heap in use: ${heapBefore / 1024} KB before recording, ${heapRecording / 1024} KB while recording")

        var mark = events.size
        val started = System.currentTimeMillis()
        while (System.currentTimeMillis() - started < 5000) {
            rule.runOnUiThread { state.dispatchRawDelta(30f) }
            Thread.sleep(16)
        }
        settle()
        val scrolling = since(mark)
        val bytes = scrolling.sumOf { it.toJson().length }
        say("scrolling for 5 s: ${scrolling.size} events, $bytes bytes of JSON, ${bytes / 5} bytes per second")
        say("largest event while scrolling: ${scrolling.maxOf { it.toJson().length }} bytes")
        assertReplayMatches("measure")

        mark = events.size
        Thread.sleep(3000)
        say("at rest for 3 s: ${since(mark).size} events")
        assertEquals(0, since(mark).size)
        assertTrue(wireframes > 50)
    }
}
