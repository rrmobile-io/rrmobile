package io.rrmobile.android

import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import android.os.ParcelFileDescriptor
import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import android.view.WindowInsets
import android.view.inputmethod.InputMethodManager
import androidx.activity.ComponentActivity
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.lifecycle.Lifecycle
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import io.rrmobile.android.compose.rrBlock
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.take
import kotlinx.coroutines.flow.toList
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

/** Batch 7: touches, focus, screens, checkouts, the app's own events and the other ways to receive events. */
@RunWith(AndroidJUnit4::class)
class InteractionTest : RecorderTest() {
    private val density get() = rule.activity.resources.displayMetrics.density

    /** The middle of a tagged view on the screen, in pixels. */
    private fun centre(tag: String): Offset {
        val node = rule.onNodeWithTag(tag).fetchSemanticsNode()
        return node.positionOnScreen + Offset(node.size.width / 2f, node.size.height / 2f)
    }

    /** Sends a real touch through the system, so it reaches the window the way a finger's does. */
    private fun send(
        downTime: Long,
        action: Int,
        points: List<Offset>,
        index: Int = 0,
        ids: List<Int> = points.indices.toList(),
    ) {
        val properties =
            Array(points.size) {
                MotionEvent.PointerProperties().apply {
                    id = ids[it]
                    toolType = MotionEvent.TOOL_TYPE_FINGER
                }
            }
        val coords =
            Array(points.size) {
                MotionEvent.PointerCoords().apply {
                    x = points[it].x
                    y = points[it].y
                    pressure = 1f
                    size = 1f
                }
            }
        val full =
            if (action == MotionEvent.ACTION_POINTER_DOWN || action == MotionEvent.ACTION_POINTER_UP) {
                action or (index shl MotionEvent.ACTION_POINTER_INDEX_SHIFT)
            } else {
                action
            }
        val event =
            MotionEvent
                .obtain(
                    downTime,
                    SystemClock.uptimeMillis(),
                    full,
                    points.size,
                    properties,
                    coords,
                    0,
                    0,
                    1f,
                    1f,
                    0,
                    0,
                    InputDevice.SOURCE_TOUCHSCREEN,
                    0,
                )
        InstrumentationRegistry.getInstrumentation().sendPointerSync(event)
        event.recycle()
    }

    private fun shell(command: String) {
        val output = InstrumentationRegistry.getInstrumentation().uiAutomation.executeShellCommand(command)
        ParcelFileDescriptor.AutoCloseInputStream(output).use { it.readBytes() }
    }

    private fun wake() {
        shell("input keyevent KEYCODE_WAKEUP")
        shell("wm dismiss-keyguard")
    }

    /** How much of the window the on-screen keyboard covers, in pixels. 0 when there is none. */
    private fun keyboardPixels(): Int {
        val decor = rule.activity.window.decorView
        val insets = decor.rootWindowInsets ?: return 0
        if (Build.VERSION.SDK_INT >= 30) {
            return if (insets.isVisible(WindowInsets.Type.ime())) insets.getInsets(WindowInsets.Type.ime()).bottom else 0
        }
        val frame = Rect()
        decor.getWindowVisibleDisplayFrame(frame)
        val covered = decor.height - frame.bottom
        return if (covered > decor.height / 5) covered else 0
    }

    private fun tap(at: Offset) {
        val down = SystemClock.uptimeMillis()
        send(down, MotionEvent.ACTION_DOWN, listOf(at))
        send(down, MotionEvent.ACTION_UP, listOf(at))
    }

    /** Where a screen position is in the recording: points from the corner of the app's window. */
    private fun recorded(at: Offset): Pair<Float, Float> {
        val origin = IntArray(2)
        rule.activity.window.decorView
            .getLocationOnScreen(origin)
        return (at.x - origin[0]) / density to (at.y - origin[1]) / density
    }

    private fun List<Event>.touches() = filter { it.type == 3 && (it.data["source"] == 2 || it.data["source"] == 6) }

    @Test
    fun aFingerGoesDownMovesAndComesUp() {
        show {
            Box(Modifier.testTag("target").size(160.dp).background(Color.Red))
            Box(Modifier.testTag("blocked").size(120.dp).rrBlock()) { BasicText("secret") }
        }
        record()
        val target = latestSnapshot().tagged("target")["id"]
        val start = centre("target")
        var mark = events.size

        val down = SystemClock.uptimeMillis()
        send(down, MotionEvent.ACTION_DOWN, listOf(start))
        repeat(8) {
            Thread.sleep(60)
            send(down, MotionEvent.ACTION_MOVE, listOf(start + Offset(0f, 8f * (it + 1))))
        }
        send(down, MotionEvent.ACTION_UP, listOf(start + Offset(0f, 64f)))
        settle()

        val touches = since(mark).touches()
        val first = touches.first().data
        val (x, y) = recorded(start)
        assertEquals(2, first["source"])
        assertEquals(7, first["type"])
        assertEquals(target, first["id"])
        assertEquals(x, first["x"] as Float, 0.11f)
        assertEquals(y, first["y"] as Float, 0.11f)
        assertEquals(2, first["pointerType"])
        assertEquals(0, first["pointerId"])

        val last = touches.last().data
        assertEquals(9, last["type"])
        assertEquals(target, last["id"])
        assertEquals(0, last["pointerId"])
        assertEquals(y + 64f / density, last["y"] as Float, 0.11f)

        // Everything between is touch movement: batched, sampled, and placed in time by a negative offset.
        val moves = touches.subList(1, touches.size - 1)
        assertTrue(moves.isNotEmpty() && moves.all { it.data["source"] == 6 })
        val positions = moves.flatMap { move -> move.data.list("positions").map { move.timestamp to it } }
        assertTrue("positions: ${positions.size}", positions.size in 3..8)
        assertTrue(
            positions.all { (_, position) ->
                (position["timeOffset"] as Long) <= 0 && position["id"] == target && !position.containsKey("pointerId")
            },
        )
        val times = positions.map { (timestamp, position) -> timestamp + position["timeOffset"] as Long }
        assertEquals(times.sorted(), times)
        times.zipWithNext { before, after -> assertTrue("sampled every 50 ms", after - before >= 50) }
        assertTrue(times.first() >= touches.first().timestamp)

        // A touch on a blocked view is recorded, with the placeholder as its target.
        mark = events.size
        tap(centre("blocked"))
        settle()
        val placeholder = latestSnapshot().single { it["label"] == "blocked" }["id"]
        assertEquals(listOf(7 to placeholder, 9 to placeholder), since(mark).touches().map { it.data["type"] to it.data["id"] })
        assertInOrder()
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun twoFingersAreToldApart() {
        show {
            Box(Modifier.testTag("left").size(150.dp).background(Color.Red))
            Box(Modifier.testTag("right").size(150.dp).background(Color.Blue))
        }
        record()
        val snapshot = latestSnapshot()
        val a = centre("left")
        val b = centre("right")
        val mark = events.size

        val down = SystemClock.uptimeMillis()
        send(down, MotionEvent.ACTION_DOWN, listOf(a))
        send(down, MotionEvent.ACTION_POINTER_DOWN, listOf(a, b), index = 1)
        repeat(4) {
            Thread.sleep(60)
            val shift = Offset(6f * (it + 1), 0f)
            send(down, MotionEvent.ACTION_MOVE, listOf(a + shift, b + shift))
        }
        // The first finger leaves; the second keeps its number.
        send(down, MotionEvent.ACTION_POINTER_UP, listOf(a, b), index = 0)
        send(down, MotionEvent.ACTION_UP, listOf(b), ids = listOf(1))
        settle()

        val touches = since(mark).touches()
        val interactions = touches.filter { it.data["source"] == 2 }.map { Triple(it.data["type"], it.data["pointerId"], it.data["id"]) }
        val left = snapshot.tagged("left")["id"]
        val right = snapshot.tagged("right")["id"]
        assertEquals(listOf(Triple(7, 0, left), Triple(7, 1, right), Triple(9, 0, left), Triple(9, 1, right)), interactions)
        val positions = touches.filter { it.data["source"] == 6 }.flatMap { it.data.list("positions") }
        // The first finger's positions leave pointerId out.
        assertTrue(positions.any { !it.containsKey("pointerId") && it["id"] == left })
        assertTrue(positions.any { it["pointerId"] == 1 && it["id"] == right })
        assertTrue(positions.all { !it.containsKey("pointerId") || it["pointerId"] == 1 })
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun samplingTurnsTouchEventsOff() {
        show { Box(Modifier.testTag("target").size(160.dp).background(Color.Red)) }
        record(
            RecordOptions {
                sampling =
                    Sampling {
                        touchMove = null
                        touchInteractions = mapOf(TouchInteraction.TouchEnd to false)
                    }
            },
        )
        val start = centre("target")
        val mark = events.size
        val down = SystemClock.uptimeMillis()
        send(down, MotionEvent.ACTION_DOWN, listOf(start))
        repeat(4) {
            Thread.sleep(60)
            send(down, MotionEvent.ACTION_MOVE, listOf(start + Offset(0f, 8f * (it + 1))))
        }
        send(down, MotionEvent.ACTION_UP, listOf(start))
        settle(700)
        assertEquals(listOf(2 to 7), since(mark).touches().map { it.data["source"] to it.data["type"] })
    }

    @Test
    fun aTouchInADialogAndFocusOnAnInput() {
        var open by mutableStateOf(false)
        show {
            BasicTextField(rememberTextFieldState(), Modifier.testTag("first").width(200.dp))
            BasicTextField(rememberTextFieldState(), Modifier.testTag("second").width(200.dp))
            if (open) {
                Dialog(onDismissRequest = {}) {
                    Box(Modifier.testTag("sheet").size(200.dp).background(Color.White))
                }
            }
        }
        record()
        val snapshot = latestSnapshot()
        val first = snapshot.tagged("first")["id"]
        val second = snapshot.tagged("second")["id"]
        var mark = events.size

        rule.onNodeWithTag("first").performClick()
        settle()
        // Focus and blur name the input and no position.
        assertEquals(listOf(mapOf("source" to 2, "type" to 5, "id" to first)), since(mark).incremental(2))
        mark = events.size
        rule.onNodeWithTag("second").performClick()
        settle()
        assertEquals(
            listOf(mapOf("source" to 2, "type" to 6, "id" to first), mapOf("source" to 2, "type" to 5, "id" to second)),
            since(mark).incremental(2),
        )

        // A dialog is another window. A touch in it is still measured from the app's window.
        rule.runOnUiThread { open = true }
        settle()
        assertReplayMatches("dialog")
        val sheet = latestSnapshot().tagged("sheet")["id"]
        val at = centre("sheet")
        mark = events.size
        tap(at)
        settle()
        val start = since(mark).touches().first().data
        assertEquals(7, start["type"])
        assertEquals(sheet, start["id"])
        val (x, y) = recorded(at)
        assertEquals(x, start["x"] as Float, 0.11f)
        assertEquals(y, start["y"] as Float, 0.11f)
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun customEventsAnnotationsAndPlugins() {
        show { BasicText("Hello", Modifier.testTag("greeting")) }
        val stopped = AtomicInteger()
        val given = CopyOnWriteArrayList<Any?>()
        var push: ((Any?) -> Unit)? = null
        val plugin =
            RecordPlugin(
                name = "test/counter@1",
                options = mapOf("every" to 2),
                observer = { callback, context, options ->
                    given += options
                    given += context
                    push = callback
                    val stopObserver: () -> Unit = { stopped.incrementAndGet() }
                    stopObserver
                },
                eventProcessor = { event ->
                    if (event.type == 5) Event(event.type, event.data + ("seen" to true), event.timestamp) else event
                },
            )
        val failing =
            RecordPlugin(
                name = "test/failing@1",
                eventProcessor = { event -> if (event.type == 8) throw IllegalStateException("boom") else event },
            )
        val reserved =
            RecordPlugin(name = "rrmobile/mine@1", observer = { _, _, _ -> throw AssertionError("a reserved plugin must not run") })
        rule.runOnUiThread {
            stop =
                RRMobile.record(
                    application,
                    RecordOptions {
                        plugins = listOf(plugin, failing, reserved)
                        errorHandler = {
                            errors += it
                        }
                    },
                ) { event, isCheckout ->
                    events += event
                    checkouts += isCheckout
                }
            // Added before the first snapshot exists: it follows the snapshot.
            RRMobile.addCustomEvent("early")
        }
        waitFor("the early custom event") { events.size >= 3 }
        assertEquals(listOf(4, 2, 5), events.take(3).map { it.type })
        assertEquals(mapOf("tag" to "early", "payload" to null, "seen" to true), events[2].data)
        assertTrue(events[2].timestamp >= events[1].timestamp)
        assertEquals(listOf(mapOf("every" to 2), application), given.toList())
        assertEquals("the reserved name is reported", 1, errors.size)
        errors.clear()

        val mark = events.size
        RRMobile.addCustomEvent("checkout", mapOf("step" to 2, "items" to listOf("a", "b")))
        RRMobile.addAnnotation(Annotation.Caption("Paying"))
        RRMobile.addAnnotation(Annotation.Caption())
        RRMobile.addAnnotation(Annotation.TimelineMarker(""))
        RRMobile.addAnnotation(Annotation.TimelineMarker("Paid"))
        push!!.invoke(mapOf("count" to 4))
        waitFor("five more events") { events.size >= mark + 5 }
        settle()
        val added = since(mark)
        assertEquals(listOf(5, 8, 8, 8, 6), added.map { it.type })
        assertEquals(
            mapOf("tag" to "checkout", "payload" to mapOf("step" to 2, "items" to listOf("a", "b")), "seen" to true),
            added[0].data,
        )
        assertEquals(mapOf("type" to "caption", "text" to "Paying"), added[1].data)
        assertEquals(mapOf("type" to "caption"), added[2].data)
        // The marker with no text was ignored.
        assertEquals(mapOf("type" to "timelineMarker", "text" to "Paid"), added[3].data)
        assertEquals(mapOf("plugin" to "test/counter@1", "payload" to mapOf("count" to 4)), added[4].data)
        // A failing event processor is reported and skipped; the event still arrives.
        assertEquals(3, errors.size)
        assertTrue(checkouts.none { it })
        assertInOrder()

        stop?.invoke()
        waitFor("the plugin's observer to stop") { stopped.get() == 1 }
        val size = events.size
        RRMobile.addCustomEvent("late")
        push.invoke("late")
        Thread.sleep(300)
        assertEquals(size, events.size)
    }

    private fun screenNames(): List<Any?> = events.filter { it.type == 4 }.map { it.data["href"] }

    @Test
    fun screenNameAfterAnotherActivity() {
        show { BasicText("First") }
        RRMobile.setScreenName("Cart")
        record()

        // Another activity in front is a new screen, with the activity's own name.
        rule.runOnUiThread { rule.activity.startActivity(Intent(rule.activity, OtherActivity::class.java)) }
        waitFor("the other activity's screen") { screenNames().lastOrNull() == "OtherActivity" }

        // An app names its screen again as soon as its activity is resumed. The activity that is
        // closing still has its window then, and the name has to hold all the same.
        val renames =
            object : Application.ActivityLifecycleCallbacks {
                override fun onActivityResumed(activity: Activity) {
                    if (activity === rule.activity) RRMobile.setScreenName("Cart")
                }

                override fun onActivityCreated(
                    activity: Activity,
                    savedInstanceState: Bundle?,
                ) {}

                override fun onActivityStarted(activity: Activity) {}

                override fun onActivityPaused(activity: Activity) {}

                override fun onActivityStopped(activity: Activity) {}

                override fun onActivitySaveInstanceState(
                    activity: Activity,
                    outState: Bundle,
                ) {}

                override fun onActivityDestroyed(activity: Activity) {}
            }
        application.registerActivityLifecycleCallbacks(renames)
        try {
            rule.runOnUiThread { OtherActivity.current?.finish() }
            waitFor("the first screen again") { screenNames().lastOrNull() == "Cart" }
            waitFor("the other activity to be gone") { OtherActivity.current == null }
            settle(600)
            assertEquals(listOf<Any?>("Cart", "OtherActivity", "Cart"), screenNames())
        } finally {
            application.unregisterActivityLifecycleCallbacks(renames)
        }
    }

    @Test
    fun screenNamesAndCheckouts() {
        var count by mutableIntStateOf(0)
        show { BasicText("Count $count", Modifier.testTag("count")) }
        // A name given before the recording starts is the first screen's name.
        RRMobile.setScreenName("Home")
        record(RecordOptions { checkoutEveryNth = 2 })
        assertEquals("Home", events[0].data["href"])
        assertEquals(listOf(false, false), checkouts.toList())

        // A new screen name is a new screen: a meta event and a full snapshot, as a checkout.
        var mark = events.size
        RRMobile.setScreenName("Cart")
        waitFor("the cart screen") { events.size >= mark + 2 }
        settle()
        assertEquals(listOf(4, 2), since(mark).map { it.type })
        assertEquals("Cart", events[mark].data["href"])
        assertEquals(listOf(true, true), checkouts.drop(mark))
        // The same name again changes nothing.
        mark = events.size
        RRMobile.setScreenName("Cart")
        settle()
        assertEquals(emptyList<Event>(), since(mark))

        // checkoutEveryNth: after two incremental events, a checkout with the tree as it is then.
        rule.runOnUiThread { count = 1 }
        settle()
        assertEquals(listOf(3), since(mark).map { it.type })
        rule.runOnUiThread { count = 2 }
        settle()
        assertEquals(listOf(3, 3, 4, 2), since(mark).map { it.type })
        assertEquals(listOf(false, false, true, true), checkouts.drop(mark))
        assertEquals("Cart", events[mark + 2].data["href"])
        assertEquals("Count 2", latestSnapshot().tagged("count")["text"])
        assertEquals(events[mark + 1].timestamp, events[mark + 2].timestamp)
        // The count starts again.
        mark = events.size
        rule.runOnUiThread { count = 3 }
        settle()
        assertEquals(listOf(3), since(mark).map { it.type })

        // Another activity comes to the front (the test library starts one of its own): that is
        // a new screen with the activity's name, and the name set by hand no longer holds.
        mark = events.size
        rule.activityRule.scenario.moveToState(Lifecycle.State.CREATED)
        waitFor("the other activity's screen") { since(mark).any { it.type == 2 } }
        val other = since(mark).first { it.type == 4 }.data["href"]
        assertTrue("$other", other != "Cart" && other != "ComponentActivity" && other != "")
        mark = events.size
        rule.activityRule.scenario.moveToState(Lifecycle.State.RESUMED)
        waitFor("the first activity's screen") { since(mark).any { it.type == 2 } }
        assertEquals("ComponentActivity", since(mark).first { it.type == 4 }.data["href"])
        // The app never left the foreground.
        assertEquals(emptyList<Any?>(), events.filter { it.type == 6 }.map { it.data })
        assertTrue(checkouts.drop(mark).all { it })
        assertInOrder()
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun aCheckoutAfterSomeTimeAndInvalidOptions() {
        var count by mutableIntStateOf(0)
        show { BasicText("Count $count", Modifier.testTag("count")) }
        record(
            RecordOptions {
                checkoutEveryNms = 400
                checkoutEveryNth = 0
                sampling = Sampling { scroll = -5 }
            },
        )
        // The two invalid values are reported and replaced by their defaults.
        assertEquals(2, errors.size)
        errors.clear()

        var mark = events.size
        rule.runOnUiThread { count = 1 }
        settle(200)
        assertEquals(listOf(3), since(mark).map { it.type })
        // Time alone does nothing: the checkout comes with the next incremental event.
        Thread.sleep(500)
        assertEquals(listOf(3), since(mark).map { it.type })
        mark = events.size
        rule.runOnUiThread { count = 2 }
        settle(200)
        assertEquals(listOf(3, 4, 2), since(mark).map { it.type })
        assertEquals(listOf(false, true, true), checkouts.drop(mark))
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun backgroundAndForeground() {
        var count by mutableIntStateOf(0)
        show { BasicText("Count $count", Modifier.testTag("count")) }
        record()
        var mark = events.size
        // With the screen off the app has no visible activity, as when the user leaves it.
        try {
            shell("input keyevent KEYCODE_SLEEP")
            waitFor("the background event") { events.size > mark }
        } catch (error: Throwable) {
            wake()
            throw error
        }
        assertEquals(6, events[mark].type)
        assertEquals(mapOf("plugin" to "rrmobile/lifecycle@1", "payload" to mapOf("state" to "background")), events[mark].data)

        // Nothing is read in the background.
        mark = events.size
        rule.runOnUiThread { count = 5 }
        Thread.sleep(500)
        assertEquals(emptyList<Event>(), since(mark))

        wake()
        waitFor("the checkout after returning") { events.size >= mark + 3 }
        settle()
        val back = since(mark)
        assertEquals("$back", listOf(6, 4, 2), back.take(3).map { it.type })
        assertEquals(mapOf("state" to "foreground"), back[0].data["payload"])
        assertEquals(listOf(false, true, true), checkouts.drop(mark).take(3))
        // Compose drew nothing while the screen was off, so the new text may arrive just after the checkout.
        assertReplayMatches("foreground")
        assertEquals("Count 5", latestSnapshot().tagged("count")["text"])
        assertInOrder()
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun theKeyboardOpens() {
        show { BasicTextField(rememberTextFieldState(), Modifier.testTag("field").width(200.dp)) }
        record()
        val mark = events.size
        rule.onNodeWithTag("field").performClick()
        // An emulator with a hardware keyboard shows no on-screen one. Then there is nothing to check.
        val shown = runCatching { waitFor("the keyboard", 4000) { keyboardPixels() > 0 } }.isSuccess
        assumeTrue("no on-screen keyboard on this device", shown)
        waitFor("the keyboard event") { since(mark).any { it.type == 6 && it.data["plugin"] == "rrmobile/keyboard@1" } }
        settle(600)
        val keyboard = since(mark).last { it.type == 6 && it.data["plugin"] == "rrmobile/keyboard@1" }.data["payload"] as Map<*, *>
        assertEquals(true, keyboard["visible"])
        val expected = keyboardPixels() / density
        assertEquals(expected, keyboard["height"] as Float, 0.11f)
        assertTrue(expected > 100f)
        // The language is the keyboard's own, and is missing when the keyboard names none (feature spec 017, rule 30).
        val subtype = (rule.activity.getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager).currentInputMethodSubtype

        @Suppress("DEPRECATION")
        val language = subtype?.languageTag?.ifEmpty { null } ?: subtype?.locale?.replace('_', '-')
        assertEquals(language?.ifEmpty { null }, keyboard["language"])

        val before = events.size
        rule.runOnUiThread {
            val manager = rule.activity.getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
            manager.hideSoftInputFromWindow(rule.activity.window.decorView.windowToken, 0)
        }
        waitFor("the keyboard to close") {
            since(before).any { it.type == 6 && (it.data["payload"] as? Map<*, *>)?.get("visible") == false }
        }
        val closed = since(before).last { it.type == 6 && it.data["plugin"] == "rrmobile/keyboard@1" }.data["payload"] as Map<*, *>
        assertEquals(mapOf("visible" to false, "height" to 0f), closed)
        // The keyboard is never part of the tree.
        assertTrue(latestSnapshot().none { it["type"] == "root" && children(it).size != 1 })
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun theWindowChangesSize() {
        show { BasicText("Hello", Modifier.testTag("greeting")) }
        record()
        val portrait = events[0].data
        val mark = events.size
        try {
            rule.activityRule.scenario.onActivity { it.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE }
            waitFor("the new size", 8000) { since(mark).any { it.type == 2 } }
            Thread.sleep(600)
            val turned = since(mark)
            // The activity is rebuilt for the new size. That is not the app going to the background.
            assertTrue(turned.none { it.type == 6 && it.data["plugin"] == "rrmobile/lifecycle@1" })
            val resize = turned.first { it.type == 3 && it.data["source"] == 4 }
            assertTrue((resize.data["width"] as Float) > (resize.data["height"] as Float))
            assertTrue((portrait["width"] as Float) < (portrait["height"] as Float))
            // Straight after it: a meta event with the new size and a full snapshot, as a checkout.
            val at = turned.indexOf(resize)
            assertEquals(listOf(4, 2), turned.subList(at + 1, at + 3).map { it.type })
            assertEquals(resize.data["width"], turned[at + 1].data["width"])
            assertEquals(resize.data["height"], turned[at + 1].data["height"])
            assertEquals(listOf(true, true), checkouts.subList(mark + at + 1, mark + at + 3))
            assertInOrder()
            assertEquals(emptyList<Throwable>(), errors.toList())
        } finally {
            rule.activityRule.scenario.onActivity { it.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_PORTRAIT }
            Thread.sleep(1500)
        }
    }

    @Test
    fun anExecutorForEmitAndAFlowOfEvents() {
        var count by mutableIntStateOf(0)
        show { BasicText("Count $count", Modifier.testTag("count")) }
        val threads = CopyOnWriteArrayList<String>()
        val executor = Executors.newSingleThreadExecutor { task -> Thread(task, "app-emit") }
        rule.runOnUiThread {
            stop =
                RRMobile.record(
                    application,
                    RecordOptions {
                        emitExecutor = executor
                        errorHandler = { errors += it }
                    },
                ) { event, _ ->
                    threads += Thread.currentThread().name
                    events += event
                }
        }
        waitFor("the first snapshot") { events.size >= 2 }
        rule.runOnUiThread { count = 1 }
        settle()
        assertEquals(listOf(4, 2, 3), events.map { it.type })
        assertEquals(setOf("app-emit"), threads.toSet())
        assertInOrder()

        // While that recording is active, the flow fails instead of starting a second one.
        val refused = runCatching { runBlocking { RRMobile.recordAsFlow(application).first() } }.exceptionOrNull()
        assertTrue("$refused", refused is IllegalStateException)
        stop?.invoke()
        executor.shutdown()

        // Collecting starts a recording; the collector going away stops it.
        val collected = runBlocking { withTimeout(5000) { RRMobile.recordAsFlow(application).take(2).toList() } }
        assertEquals(listOf(4, 2), collected.map { it.event.type })
        assertFalse(collected.any { it.isCheckout })
        Thread.sleep(200)
        events.clear()
        record()
        assertEquals(listOf(4, 2), events.take(2).map { it.type })
        assertEquals(emptyList<Throwable>(), errors.toList())
    }
}

/** A second activity, for the screen change that no navigation library takes part in. */
class OtherActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        current = this
        setContentView(ComposeView(this).apply { setContent { BasicText("Other") } })
    }

    override fun onDestroy() {
        if (current === this) current = null
        super.onDestroy()
    }

    companion object {
        @Volatile
        var current: OtherActivity? = null
    }
}
