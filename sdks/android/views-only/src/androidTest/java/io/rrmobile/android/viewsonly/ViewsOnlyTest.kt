package io.rrmobile.android.viewsonly

import android.app.Activity
import android.app.Application
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.StateListDrawable
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.widget.CheckBox
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.SeekBar
import android.widget.Switch
import android.widget.TextView
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import io.rrmobile.android.Event
import io.rrmobile.android.RRMobile
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.StopHandle
import io.rrmobile.android.rrIdentifier
import io.rrmobile.android.rrMask
import io.rrmobile.android.upload.RRMobileUpload
import io.rrmobile.android.upload.UploadOptions
import mockwebserver3.Dispatcher
import mockwebserver3.MockResponse
import mockwebserver3.MockWebServer
import mockwebserver3.RecordedRequest
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import org.junit.runner.RunWith
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/** The activity the test shows its views in. */
class PlainActivity : Activity()

/** A view of the app's own that draws a red box in code. */
class DrawnView(
    context: Context,
) : View(context) {
    private val paint = Paint().apply { color = Color.RED }

    override fun onDraw(canvas: Canvas) {
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint)
    }
}

/**
 * The recorder in an app that has no Compose, no AppCompat and no Material Components (feature
 * spec 007, rules 40 and 41): it starts, records Android views, and places a touch. The uploader
 * sends such a recording.
 */
@RunWith(AndroidJUnit4::class)
class ViewsOnlyTest {
    private val events = CopyOnWriteArrayList<Event>()
    private val errors = CopyOnWriteArrayList<Throwable>()
    private var stop: StopHandle? = null

    /** A test that fails leaves no recording running for the next one. */
    @After
    fun stopRecording() {
        InstrumentationRegistry.getInstrumentation().runOnMainSync {
            stop?.invoke()
            stop = null
        }
        RRMobileUpload.stop(true)
    }

    @Test
    fun recordsViewsInAnAppWithoutCompose() {
        // This APK holds the recorder and none of the libraries it reads when an app has them.
        for (name in listOf(
            "androidx.compose.ui.platform.AndroidComposeView",
            "androidx.compose.runtime.Composer",
            "androidx.appcompat.app.AppCompatActivity",
            "com.google.android.material.button.MaterialButton",
        )) {
            try {
                Class.forName(name)
                fail("$name is in the APK")
            } catch (_: ClassNotFoundException) {
            }
        }

        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val application = instrumentation.targetContext.applicationContext as Application
        ActivityScenario.launch(PlainActivity::class.java).use { scenario ->
            lateinit var title: TextView
            scenario.onActivity { activity ->
                val column = LinearLayout(activity)
                column.orientation = LinearLayout.VERTICAL
                column.setBackgroundColor(Color.rgb(0x22, 0x44, 0x66))
                column.setPadding(40, 200, 40, 40)
                title =
                    TextView(activity).also {
                        it.text = "Plain views"
                        it.rrIdentifier("title")
                        column.addView(it)
                    }
                column.addView(EditText(activity).also { it.setText("typed") })
                column.addView(
                    TextView(activity).also {
                        it.text = "Secret"
                        it.rrMask()
                    },
                )
                activity.setContentView(column)
            }
            drawn(scenario, title)
            scenario.onActivity {
                stop = RRMobile.record(application, RecordOptions { errorHandler = { errors += it } }) { event, _ -> events += event }
            }
            waitFor("the first snapshot") { events.size >= 2 }
            val json = events[1].toJson()
            assertTrue(json, json.contains("\"identifier\":\"title\""))
            assertTrue(json, json.contains("\"text\":\"Plain views\""))
            assertTrue(json, json.contains("\"backgroundColor\":\"#224466\""))
            // An input is masked unless an option says otherwise, and a marker masks a text.
            assertTrue(json, json.contains("\"type\":\"input\""))
            assertTrue(json, json.contains("\"value\":\"*****\""))
            assertTrue(json, json.contains("\"text\":\"******\""))
            assertFalse(json, json.contains("typed") || json.contains("Secret"))

            // A touch is placed on the wireframe under it, which also reads the view tree.
            val titleId = Regex("\"id\":(\\d+),\"type\":\"text\",[^{}]*\"identifier\":\"title\"").find(json)!!.groupValues[1]
            val location = IntArray(2)
            scenario.onActivity { title.getLocationOnScreen(location) }
            val x = location[0] + title.width / 2f
            val y = location[1] + title.height / 2f
            val mark = events.size
            val down = SystemClock.uptimeMillis()
            instrumentation.sendPointerSync(MotionEvent.obtain(down, down, MotionEvent.ACTION_DOWN, x, y, 0))
            instrumentation.sendPointerSync(MotionEvent.obtain(down, down + 30, MotionEvent.ACTION_UP, x, y, 0))
            waitFor("the touch") { events.drop(mark).any { it.toJson().contains("\"id\":$titleId") } }

            // A change to a view is found at the next reading.
            scenario.onActivity { title.text = "Changed" }
            waitFor("the change") { events.drop(mark).any { it.toJson().contains("Changed") } }
            scenario.onActivity { stop?.invoke() }
        }
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    /**
     * Controls and a view's own drawing code (feature spec 007, rules 24 to 29) are read with no
     * AppCompat and no Material Components in the app: nothing the recorder knows of those two
     * is loaded, and nothing fails.
     */
    @Test
    fun recordsControlsAndDrawingCodeWithoutTheLibraries() {
        val application = InstrumentationRegistry.getInstrumentation().targetContext.applicationContext as Application
        ActivityScenario.launch(PlainActivity::class.java).use { scenario ->
            lateinit var check: CheckBox
            scenario.onActivity { activity ->
                val column = LinearLayout(activity)
                column.orientation = LinearLayout.VERTICAL
                check =
                    CheckBox(activity).also {
                        it.text = "Agree"

                        // The button looks different when checked, as a real one does: a change of
                        // state that changes nothing on the screen draws no frame, and the recorder
                        // reads the views when a frame is drawn.
                        fun square(color: Int) =
                            GradientDrawable().apply {
                                setColor(color)
                                setSize(40, 40)
                            }
                        it.buttonDrawable =
                            StateListDrawable().apply {
                                addState(intArrayOf(android.R.attr.state_checked), square(Color.GREEN))
                                addState(intArrayOf(), square(Color.BLUE))
                            }
                        column.addView(it)
                    }
                column.addView(Switch(activity))
                column.addView(SeekBar(activity).also { it.progress = 30 })
                column.addView(ProgressBar(activity), LinearLayout.LayoutParams(80, 80))
                column.addView(DrawnView(activity), LinearLayout.LayoutParams(60, 40))
                activity.setContentView(column)
            }
            drawn(scenario, check)
            scenario.onActivity {
                stop = RRMobile.record(application, RecordOptions { errorHandler = { errors += it } }) { event, _ -> events += event }
            }
            waitFor("the first snapshot") { events.size >= 2 }
            // A screen with no Compose says so.
            assertTrue(events[0].toJson(), events[0].toJson().contains("\"toolkit\":\"views\""))
            val json = events[1].toJson()
            // The check box holds its drawable, beside its text.
            assertTrue(
                json,
                Regex(
                    "\"type\":\"checkbox\",[^{}]*\"checked\":false[^{}]*\"children\":\\[\\{[^{}]*\"style\":\\{\"backgroundColor\":\"#0000ff\"",
                ).containsMatchIn(json),
            )
            assertTrue(json, json.contains("\"text\":\"Agree\""))
            assertTrue(json, json.contains("\"type\":\"switch\""))
            assertTrue(json, Regex("\"type\":\"slider\",[^{}]*\"value\":30,\"min\":0,\"max\":100").containsMatchIn(json))
            assertTrue(json, Regex("\"type\":\"progress\",[^{}]*\"shape\":\"circular\"").containsMatchIn(json))
            // The drawing code of the app's own view.
            assertTrue(
                json,
                Regex(
                    "\"type\":\"image\",[^\\[\\]]*\"vector\":\\{[^\\[\\]]*\"children\":\\[\\{\"type\":\"path\",[^{}]*\"fill\":\"#ff0000\"",
                ).containsMatchIn(json),
            )

            // Checking the box is an input event.
            val mark = events.size
            scenario.onActivity { check.isChecked = true }
            waitFor("the check") { events.drop(mark).any { it.toJson().contains("\"isChecked\":true") } }
            scenario.onActivity { stop?.invoke() }
        }
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun theUploaderSendsARecordingFromAnAppWithoutCompose() {
        val bodies = CopyOnWriteArrayList<String>()
        val server = MockWebServer()
        server.dispatcher =
            object : Dispatcher() {
                // No WebSocket here, so the uploader posts its events.
                override fun dispatch(request: RecordedRequest): MockResponse {
                    if (request.method == "GET") return MockResponse.Builder().code(404).build()
                    bodies += request.body?.utf8().orEmpty()
                    return MockResponse
                        .Builder()
                        .code(200)
                        .body("{\"ok\":true}")
                        .build()
                }
            }
        server.start()
        val application = InstrumentationRegistry.getInstrumentation().targetContext.applicationContext as Application
        try {
            ActivityScenario.launch(PlainActivity::class.java).use { scenario ->
                lateinit var title: TextView
                scenario.onActivity { activity ->
                    title = TextView(activity).also { it.text = "Plain views" }
                    activity.setContentView(title)
                }
                drawn(scenario, title)
                val options =
                    UploadOptions(
                        serverUrl = "http://localhost:${server.port}/recordings/{recordingId}/events/ws",
                        publicApiKey = "public_key_test",
                    ) {
                        record = RecordOptions { errorHandler = { errors += it } }
                    }
                scenario.onActivity { RRMobileUpload.start(application, options) }
                waitFor("the recording to arrive") { bodies.any { it.contains("\"text\":\"Plain views\"") } }
            }
        } finally {
            RRMobileUpload.stop(true)
            server.close()
        }
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    /** Waits until two more frames have been drawn. */
    private fun drawn(
        scenario: ActivityScenario<PlainActivity>,
        view: View,
    ) {
        val latch = CountDownLatch(1)
        scenario.onActivity { view.postOnAnimation { view.postOnAnimation { latch.countDown() } } }
        latch.await(5, TimeUnit.SECONDS)
    }

    private fun waitFor(
        what: String,
        condition: () -> Boolean,
    ) {
        val end = System.currentTimeMillis() + 10000
        while (!condition()) {
            if (System.currentTimeMillis() >
                end
            ) {
                throw AssertionError(
                    "Timed out waiting for $what. Errors: $errors. Events: ${events.takeLast(4).map { it.toJson().take(600) }}",
                )
            }
            Thread.sleep(20)
        }
    }
}
