package io.rrmobile.kmp

import io.rrmobile.kmp.internal.Differ
import io.rrmobile.kmp.internal.PlatformInfo
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecordingSession
import io.rrmobile.kmp.internal.Wireframe
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** The recording of the desktop: readings in, events out (feature spec 013, rules 32 and 33). */
@OptIn(RRMobileInternalApi::class)
class SessionTest {
    private val platform = PlatformInfo(os = "macos", osVersion = "26", locale = "en-US", appVersion = "1.0", appBuild = "1")

    private fun reading(text: String, width: Double = 400.0, limited: Boolean = false): Reading {
        val root = Wireframe(1, "root").apply {
            this.width = width
            height = 800.0
        }
        root.children.add(
            Wireframe(2, "text").apply {
                this.width = 100.0
                height = 20.0
                props["text"] = text
            },
        )
        return Reading(root, density = 2.0, rightToLeft = false, defaultScreenName = "Shop", limited = limited, builtWith = "1.13.0")
    }

    private fun record(options: RecordOptions = RecordOptions(), expected: Int, feed: (RecordingSession) -> Unit): List<Pair<Event, Boolean>> {
        val events = CopyOnWriteArrayList<Pair<Event, Boolean>>()
        val session = RecordingSession(options, { event, isCheckout -> events.add(event to isCheckout) }, platform)
        session.start()
        try {
            feed(session)
            val deadline = System.currentTimeMillis() + 5_000
            while (events.size < expected && System.currentTimeMillis() < deadline) Thread.sleep(10)
            Thread.sleep(100)
        } finally {
            session.stop()
        }
        return events.toList()
    }

    @Suppress("UNCHECKED_CAST")
    private fun Event.map(): Map<String, Any?> = data as Map<String, Any?>

    @Test
    fun theFirstTwoEventsAreTheMetaEventAndTheFullSnapshot() {
        val events = record(expected = 3) {
            it.onReading(reading("Total: 1"))
            it.onReading(reading("Total: 1"))
            it.onReading(reading("Total: 2"))
        }
        assertEquals(listOf(4, 2, 3), events.map { it.first.type })
        val meta = events[0].first.map()
        assertEquals("Shop", meta["href"])
        assertEquals(400.0, meta["width"])
        val rrmobile = meta["rrmobile"] as Map<*, *>
        assertEquals("kmp", rrmobile["platform"])
        assertEquals("macos", rrmobile["os"])
        assertEquals("compose", rrmobile["toolkit"])
        assertFalse(events[0].second)
        val change = events[2].first.map()
        assertEquals(0, change["source"])
        assertEquals(listOf<Map<String, Any?>>(mapOf("id" to 2, "value" to "Total: 2")), change["texts"])
        assertEquals(listOf("adds", "attributes", "removes", "source", "texts"), change.keys.sorted())
    }

    @Test
    fun aNewWindowSizeIsAViewportResizeAndACheckout() {
        val events = record(expected = 5) {
            it.onReading(reading("A"))
            it.onReading(reading("A", width = 500.0))
        }
        assertEquals(listOf(4, 2, 3, 4, 2), events.map { it.first.type })
        assertEquals(4, events[2].first.map()["source"])
        assertEquals(500.0, events[2].first.map()["width"])
        assertTrue(events[3].second && events[4].second)
    }

    @Test
    fun aScreenNameAndACustomEventBeforeTheFirstReadingWait() {
        val events = record(expected = 3) {
            it.setScreenName("Checkout")
            it.addCustomEvent("paid", mapOf("total" to 3))
            it.onReading(reading("A"))
        }
        assertEquals(listOf(4, 2, 5), events.map { it.first.type })
        assertEquals("Checkout", events[0].first.map()["href"])
        assertEquals("paid", events[2].first.map()["tag"])
    }

    @Test
    fun aReadingWithoutTextSaysSoOnce() {
        val errors = CopyOnWriteArrayList<Throwable>()
        val events = record(RecordOptions(errorHandler = { errors.add(it) }), expected = 3) {
            it.onReading(reading("", limited = true))
            it.onReading(reading("", limited = true))
        }
        assertEquals(listOf(4, 2, 5), events.map { it.first.type })
        assertEquals("rrmobile-reader-limited", events[2].first.map()["tag"])
        assertEquals(mapOf("builtWith" to "1.13.0"), events[2].first.map()["payload"])
        assertEquals(1, errors.size)
    }

    // specs/api/privacy.md, "Ignore", rule 5
    @Test
    fun anIgnoredInputKeepsWhatWasRecordedAndFollowsItsPlace() {
        fun screen(value: String, y: Double) = Wireframe(1, "root").apply {
            children.add(
                Wireframe(2, "input").apply {
                    this.y = y
                    props["value"] = value
                    ignored = true
                    children.add(Wireframe(3, "text").apply { props["text"] = "hint for $value" })
                },
            )
        }
        val old = screen("a", 0.0)
        val new = screen("ab", 8.0)
        Differ.holdIgnored(old, new)
        val changes = Differ.diff(old, new)
        assertTrue(changes.inputs.isEmpty() && changes.texts.isEmpty() && changes.adds.isEmpty() && changes.removes.isEmpty())
        assertEquals(listOf<Map<String, Any?>>(mapOf("id" to 2, "attributes" to mapOf("y" to 8.0))), changes.attributes)
    }
}
