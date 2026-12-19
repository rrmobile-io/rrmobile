package io.rrmobile.android.viewsonly

import android.app.Activity
import android.app.Application
import android.graphics.Color
import android.os.SystemClock
import android.view.MotionEvent
import android.view.View
import android.widget.EditText
import android.widget.LinearLayout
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
import io.rrmobile.android.uploader.RRMobileUploader
import io.rrmobile.android.uploader.UploaderOptions
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import mockwebserver3.Dispatcher
import mockwebserver3.MockResponse
import mockwebserver3.MockWebServer
import mockwebserver3.RecordedRequest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import org.junit.runner.RunWith

/** The activity the test shows its views in. */
class PlainActivity : Activity()

/**
 * The recorder in an app that has no Compose, no AppCompat and no Material Components (feature
 * spec 007, rules 40 and 41): it starts, records Android views, and places a touch. The uploader
 * sends such a recording.
 */
@RunWith(AndroidJUnit4::class)
class ViewsOnlyTest {
    private val events = CopyOnWriteArrayList<Event>()
    private val errors = CopyOnWriteArrayList<Throwable>()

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
        var stop: StopHandle? = null
        ActivityScenario.launch(PlainActivity::class.java).use { scenario ->
            lateinit var title: TextView
            scenario.onActivity { activity ->
                val column = LinearLayout(activity)
                column.orientation = LinearLayout.VERTICAL
                column.setBackgroundColor(Color.rgb(0x22, 0x44, 0x66))
                column.setPadding(40, 200, 40, 40)
                title = TextView(activity).also {
                    it.text = "Plain views"
                    it.rrIdentifier("title")
                    column.addView(it)
                }
                column.addView(EditText(activity).also { it.setText("typed") })
                column.addView(TextView(activity).also {
                    it.text = "Secret"
                    it.rrMask()
                })
                activity.setContentView(column)
            }
            drawn(scenario, title)
            scenario.onActivity {
                stop = RRMobile.record(application, RecordOptions(errorHandler = { errors += it })) { event, _ -> events += event }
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

    @Test
    fun theUploaderSendsARecordingFromAnAppWithoutCompose() {
        val bodies = CopyOnWriteArrayList<String>()
        val server = MockWebServer()
        server.dispatcher = object : Dispatcher() {
            // No WebSocket here, so the uploader posts its events.
            override fun dispatch(request: RecordedRequest): MockResponse {
                if (request.method == "GET") return MockResponse.Builder().code(404).build()
                bodies += request.body?.utf8().orEmpty()
                return MockResponse.Builder().code(200).body("{\"ok\":true}").build()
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
                val options = UploaderOptions(
                    serverUrl = "http://localhost:${server.port}/recordings/{recordingId}/events/ws",
                    publicApiKey = "public_key_test",
                    record = RecordOptions(errorHandler = { errors += it }),
                )
                scenario.onActivity { RRMobileUploader.start(application, options) }
                waitFor("the recording to arrive") { bodies.any { it.contains("\"text\":\"Plain views\"") } }
            }
        } finally {
            RRMobileUploader.stop(true)
            server.close()
        }
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    /** Waits until two more frames have been drawn. */
    private fun drawn(scenario: ActivityScenario<PlainActivity>, view: View) {
        val latch = CountDownLatch(1)
        scenario.onActivity { view.postOnAnimation { view.postOnAnimation { latch.countDown() } } }
        latch.await(5, TimeUnit.SECONDS)
    }

    private fun waitFor(what: String, condition: () -> Boolean) {
        val end = System.currentTimeMillis() + 10000
        while (!condition()) {
            if (System.currentTimeMillis() > end) throw AssertionError("Timed out waiting for $what. Errors: $errors. Events: ${events.takeLast(4).map { it.toJson().take(600) }}")
            Thread.sleep(20)
        }
    }
}
