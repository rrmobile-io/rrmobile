package io.rrmobile.android.composenoreader

import android.app.Application
import android.view.View
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.compose.foundation.text.BasicText
import androidx.compose.ui.platform.ComposeView
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import io.rrmobile.android.Event
import io.rrmobile.android.RRMobile
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.StopHandle
import io.rrmobile.android.rrIdentifier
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

/**
 * The recorder in an app that has Compose and does not have the artifact `record-compose`
 * (feature spec 007, rule 40): it starts, records the Android views, and records a Compose
 * screen as a placeholder labelled `compose`, with nothing of what the screen shows.
 */
@RunWith(AndroidJUnit4::class)
class ComposeNoReaderTest {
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
    }

    @Test
    fun aComposeScreenIsAPlaceholderWithoutTheReader() {
        // This APK holds Compose and the recorder, and not the reader.
        Class.forName("androidx.compose.ui.platform.AndroidComposeView")
        try {
            Class.forName("io.rrmobile.android.compose.internal.Reader")
            fail("The reader of record-compose is in the APK")
        } catch (_: ClassNotFoundException) {
        }

        val application = InstrumentationRegistry.getInstrumentation().targetContext.applicationContext as Application
        ActivityScenario.launch(ComponentActivity::class.java).use { scenario ->
            lateinit var title: TextView
            scenario.onActivity { activity ->
                val column = LinearLayout(activity)
                column.orientation = LinearLayout.VERTICAL
                column.setPadding(40, 200, 40, 40)
                title =
                    TextView(activity).also {
                        it.text = "A view"
                        it.rrIdentifier("title")
                        column.addView(it)
                    }
                val compose = ComposeView(activity)
                compose.setContent { BasicText("Shown by Compose") }
                column.addView(compose, LinearLayout.LayoutParams(400, 120))
                activity.setContentView(column)
            }
            drawn(scenario, title)
            scenario.onActivity {
                stop = RRMobile.record(application, RecordOptions { errorHandler = { errors += it } }) { event, _ -> events += event }
            }
            waitFor("the first snapshot") { events.size >= 2 }
            // Nothing of Compose was read, so the recording says views.
            assertTrue(events[0].toJson(), events[0].toJson().contains("\"toolkit\":\"views\""))
            val json = events[1].toJson()
            // The view beside the Compose screen is recorded as in any app.
            assertTrue(json, json.contains("\"text\":\"A view\""))
            // The Compose screen is one placeholder, and its text is not in the recording.
            assertEquals(json, 1, Regex("\"type\":\"placeholder\"").findAll(json).count())
            assertTrue(json, Regex("\"type\":\"placeholder\",[^{}]*\"label\":\"compose\"").containsMatchIn(json))
            assertFalse(json, json.contains("Shown by Compose"))
            scenario.onActivity { stop?.invoke() }
        }
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    /** Waits until two more frames have been drawn. */
    private fun drawn(
        scenario: ActivityScenario<ComponentActivity>,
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
