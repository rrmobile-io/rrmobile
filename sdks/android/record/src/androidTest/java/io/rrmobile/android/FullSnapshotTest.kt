package io.rrmobile.android

import android.app.Application
import android.os.Build
import android.util.Log
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.text.BasicText
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.zIndex
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import io.rrmobile.android.internal.recorder.DeviceFonts
import io.rrmobile.android.internal.recorder.FontName
import io.rrmobile.android.internal.recorder.SystemFontList
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import java.io.File
import java.io.RandomAccessFile
import java.nio.channels.FileChannel
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/** Batch 1: the first two events, and what the tree walk finds on a real Compose screen. */
@RunWith(AndroidJUnit4::class)
class FullSnapshotTest {
    @get:Rule
    val rule = createComposeRule()

    private val application =
        InstrumentationRegistry.getInstrumentation().targetContext.applicationContext as Application
    private val events = CopyOnWriteArrayList<Pair<Event, Boolean>>()
    private val errors = CopyOnWriteArrayList<Throwable>()
    private var stop: StopHandle? = null

    @After
    fun stopRecording() {
        stop?.invoke()
    }

    private fun record(expected: Int): List<Pair<Event, Boolean>> {
        val latch = CountDownLatch(expected)
        rule.runOnUiThread {
            stop =
                RRMobile.record(application, RecordOptions { errorHandler = { errors += it } }) { event, isCheckout ->
                    events += event to isCheckout
                    latch.countDown()
                }
        }
        assertTrue("expected $expected events, got ${events.size}; errors: $errors", latch.await(5, TimeUnit.SECONDS))
        return events.toList()
    }

    private fun waitForEvents(count: Int) {
        val deadline = System.currentTimeMillis() + 5000
        while (events.size < count && System.currentTimeMillis() < deadline) Thread.sleep(20)
    }

    @Test
    fun firstEventsAreMetaThenFullSnapshot() {
        rule.setContent {
            Column(Modifier.fillMaxSize().testTag("screen")) {
                BasicText("Hello", Modifier.padding(16.dp).testTag("greeting"))
                // No semantics at all: the semantics tree does not contain this box.
                Box(Modifier.size(40.dp).background(Color.Red))
                // Padding belongs to the box: its outside is 46 points wide.
                Box(Modifier.padding(8.dp).size(30.dp).testTag("padded")) {
                    Box(Modifier.size(10.dp).testTag("inside_padded"))
                }
                Box(Modifier.size(100.dp).testTag("stack")) {
                    // Declared first, drawn last.
                    Box(Modifier.size(10.dp).zIndex(1f).testTag("front"))
                    Box(Modifier.size(20.dp).testTag("back"))
                }
                LazyColumn(Modifier.fillMaxWidth().height(200.dp).testTag("list")) {
                    items(100) { index -> BasicText("Row $index", Modifier.height(40.dp)) }
                }
            }
        }
        rule.waitForIdle()

        val recorded = record(2)
        val (meta, snapshot) = recorded.map { it.first }
        log("snapshot", snapshot.toJson())
        log("meta", meta.toJson())

        assertEquals(emptyList<Throwable>(), errors.toList())
        assertEquals(4, meta.type)
        assertEquals(2, snapshot.type)
        assertFalse(recorded[0].second)
        assertFalse(recorded[1].second)
        assertTrue(meta.timestamp <= snapshot.timestamp)

        assertEquals("ComponentActivity", meta.data["href"])
        val about = meta.data["rrmobile"] as Map<*, *>
        assertEquals(1, about["version"])
        assertEquals("android", about["platform"])
        assertEquals("compose", about["toolkit"])
        assertNull(about["deviceModel"])
        // The language is in every meta event, with and without includePii.
        assertTrue((about["locale"] as String).isNotEmpty())

        val root = snapshot.data["node"] as Map<*, *>
        assertEquals(1, root["id"])
        assertEquals("root", root["type"])
        assertEquals(meta.data["width"], root["width"])
        assertEquals(meta.data["height"], root["height"])
        assertNull(root["x"])

        val all = flatten(root)
        assertEquals("every id is used once", all.size, all.map { it["id"] }.toSet().size)

        val greeting = all.single { it["identifier"] == "greeting" }
        assertEquals("text", greeting["type"])
        assertEquals("Hello", greeting["text"])
        // A text is recorded with the box it was laid out in, inside its padding.
        assertEquals(16f, greeting["x"])
        assertEquals(16f, greeting["y"])
        assertTrue("greeting height ${greeting["height"]}", (greeting["height"] as Float) < 30f)

        // A view is recorded with its padding, and its children are placed inside that box.
        val padded = all.single { it["identifier"] == "padded" }
        assertEquals(0f, padded["x"])
        assertEquals(46f, padded["width"] as Float, 0.5f)
        val insidePadded = children(padded).single()
        assertEquals(8f, insidePadded["x"] as Float, 0.3f)
        assertEquals(8f, insidePadded["y"] as Float, 0.3f)

        // The box with no semantics is found, at the size it was given.
        val screen = all.single { it["identifier"] == "screen" }
        val plainBox = children(screen).single { it["identifier"] == null && it["type"] == "view" }
        assertEquals(40f, plainBox["width"] as Float, 0.3f)
        assertEquals(40f, plainBox["height"] as Float, 0.3f)

        // Children are listed from back to front.
        val stack = all.single { it["identifier"] == "stack" }
        assertEquals(listOf("back", "front"), children(stack).map { it["identifier"] })

        // A lazy list holds only the rows it has created.
        val list = all.single { it["identifier"] == "list" }
        val rows = flatten(list).filter { (it["text"] as? String)?.startsWith("Row ") == true }
        assertTrue("rows: ${rows.size}", rows.size in 5..20)
        assertEquals("Row 0", rows.first()["text"])
    }

    /** The meta event says which font the device draws each font family with. */
    @Test
    fun theMetaEventNamesTheDeviceFonts() {
        rule.setContent { BasicText("Fonts") }
        val (meta) = record(2).map { it.first }
        val fonts = (meta.data["rrmobile"] as Map<*, *>)["fonts"] as Map<*, *>
        Log.i("rrmobile-test", "fonts on API ${Build.VERSION.SDK_INT}: $fonts")
        assertTrue("fonts: $fonts", (fonts["sans-serif"] as String).isNotBlank())
        assertTrue("fonts: $fonts", fonts.keys.all { it in setOf("sans-serif", "serif", "monospace", "cursive") })
        assertTrue("fonts: $fonts", fonts.values.all { (it as String).isNotBlank() && it.length < 80 })

        // The list every Android version has, which is all there is below API 31, gives the same names.
        val families = listOf("sans-serif", "serif", "monospace", "cursive")
        val started = System.nanoTime()
        val listed = SystemFontList.read(families)
        val names =
            listed.mapValues { (_, font) ->
                RandomAccessFile(File(SystemFontList.FONTS, font.file), "r").use { file ->
                    FontName.read(file.channel.map(FileChannel.MapMode.READ_ONLY, 0, file.length()), font.index)
                }
            }
        Log
            .i(
                "rrmobile-test",
                "font list: $names from ${listed.mapValues { it.value.file }} in ${(System.nanoTime() - started) / 1_000_000.0} ms",
            )
        assertEquals(fonts, names.filterKeys { it in fonts.keys })
        val again = System.nanoTime()
        DeviceFonts.get()
        Log.i("rrmobile-test", "second reading of the fonts: ${(System.nanoTime() - again) / 1_000.0} microseconds")
    }

    @Test
    fun aDialogIsASecondWindowUnderTheRoot() {
        rule.setContent {
            Box(Modifier.fillMaxSize().testTag("screen"))
            Dialog(onDismissRequest = {}) {
                BasicText("In a dialog", Modifier.testTag("dialog_text"))
            }
        }
        rule.waitForIdle()

        val (meta, snapshot) = record(2).map { it.first }
        log("dialog", snapshot.toJson())
        val root = snapshot.data["node"] as Map<*, *>
        val windows = children(root)
        assertEquals(2, windows.size)
        // The root has the size of the activity's window, not of the dialog in front of it.
        assertEquals(meta.data["width"], root["width"])
        assertEquals(root["width"], windows[0]["width"])
        assertEquals(0f, windows[0]["x"])
        assertEquals(0f, windows[0]["y"])
        assertTrue((windows[1]["width"] as Float) < (root["width"] as Float))
        assertTrue((windows[1]["x"] as Float) > 0f)
        assertTrue((windows[1]["y"] as Float) > 0f)
        assertNotNull(flatten(windows[0]).singleOrNull { it["identifier"] == "screen" })
        assertNotNull(flatten(windows[1]).singleOrNull { it["identifier"] == "dialog_text" })
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun aSecondRecordingIsRefusedAndStopEndsEmit() {
        rule.setContent { BasicText("Hello", Modifier.testTag("greeting")) }
        rule.waitForIdle()
        val first = record(2)[1].first

        // A second call reports an error and returns a handle that does nothing.
        var secondErrors = 0
        var secondEvents = 0
        rule.runOnUiThread {
            val noop = RRMobile.record(application, RecordOptions { errorHandler = { secondErrors++ } }) { _, _ -> secondEvents++ }
            noop()
        }
        assertEquals(1, secondErrors)

        // The first recording is still active: a checkout snapshot keeps every view's id.
        rule.runOnUiThread { RRMobile.takeFullSnapshot(isCheckout = true) }
        waitForEvents(4)
        assertEquals(4, events.size)
        assertEquals(listOf(false, false, true, true), events.map { it.second })
        assertEquals(4, events[2].first.type)
        assertEquals(2, events[3].first.type)

        fun greetingId(event: Event) = flatten(event.data["node"] as Map<*, *>).single { it["identifier"] == "greeting" }["id"]
        assertEquals(greetingId(first), greetingId(events[3].first))

        // After stop, nothing more is emitted.
        rule.runOnUiThread {
            stop?.invoke()
            RRMobile.takeFullSnapshot()
        }
        rule.waitForIdle()
        Thread.sleep(300)
        assertEquals(4, events.size)
        assertEquals(0, secondEvents)
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Suppress("UNCHECKED_CAST")
    private fun children(wireframe: Map<*, *>): List<Map<*, *>> = (wireframe["children"] as? List<Map<*, *>>).orEmpty()

    private fun flatten(wireframe: Map<*, *>): List<Map<*, *>> = listOf(wireframe) + children(wireframe).flatMap { flatten(it) }

    /** Logcat cuts long lines, so the JSON is written in pieces. */
    private fun log(
        name: String,
        json: String,
    ) {
        json.chunked(3000).forEachIndexed { index, part -> Log.i("rrmobile-test", "$name[$index] $part") }
    }
}
