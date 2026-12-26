package io.rrmobile.kmp

import io.rrmobile.kmp.internal.HitTest
import io.rrmobile.kmp.internal.PlatformInfo
import io.rrmobile.kmp.internal.PointerAction
import io.rrmobile.kmp.internal.PointerSample
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecordingSession
import io.rrmobile.kmp.internal.Wireframe
import java.util.concurrent.CopyOnWriteArrayList
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** Presses, releases and moves of a pointer on the desktop (feature spec 013, rules 27 to 29). */
@OptIn(RRMobileInternalApi::class)
class PointerTest {
    private val platform = PlatformInfo(os = "macos", osVersion = "26", locale = "en-US", appVersion = "1.0", appBuild = "1")

    /** A window of 400 by 800 with a button of 100 by 20 in its top left corner. */
    private fun reading(): Reading {
        val root =
            Wireframe(1, "root").apply {
                width = 400.0
                height = 800.0
            }
        root.children.add(
            Wireframe(2, "view").apply {
                width = 100.0
                height = 20.0
            },
        )
        return Reading(root, density = 2.0, rightToLeft = false, defaultScreenName = "Shop", limited = false, builtWith = "1.13.0")
    }

    /** What the recording emits after its meta event and full snapshot, as the `data` of each event. */
    private fun record(
        sampling: Sampling = Sampling(),
        expected: Int,
        feed: (RecordingSession) -> Unit,
    ): List<Map<String, Any?>> {
        val events = CopyOnWriteArrayList<Event>()
        val session = RecordingSession(RecordOptions { this.sampling = sampling }, { event, _ -> events.add(event) }, platform)
        session.start()
        try {
            session.onReading(reading())
            feed(session)
            val deadline = System.currentTimeMillis() + 5_000
            while (events.size < expected + 2 && System.currentTimeMillis() < deadline) Thread.sleep(10)
            Thread.sleep(150)
        } finally {
            session.stop()
        }
        assertEquals(listOf(4, 2), events.take(2).map { it.type })
        return events.drop(2).map { event -> if (event.type == 3) event.data else mapOf("eventType" to event.type) }
    }

    private fun mouse(
        action: PointerAction,
        x: Double,
        y: Double,
    ) = PointerSample(action, PointerSample.MOUSE, 0, x, y)

    private fun finger(
        action: PointerAction,
        key: Long,
        x: Double,
        y: Double,
    ) = PointerSample(action, PointerSample.FINGER, key, x, y)

    @Suppress("UNCHECKED_CAST")
    private fun Map<String, Any?>.positions(): List<Map<String, Any?>> = this["positions"] as List<Map<String, Any?>>

    @Test
    fun aMouseClickIsATouchStartAndATouchEndOnTheWireframeUnderIt() {
        val events =
            record(expected = 2) {
                it.onPointer(mouse(PointerAction.Press, 10.0, 12.5))
                it.onPointer(mouse(PointerAction.Release, 300.0, 400.0))
            }
        assertEquals(
            listOf<Map<String, Any?>>(
                mapOf("source" to 2, "type" to 7, "id" to 2, "x" to 10.0, "y" to 12.5, "pointerType" to 0, "pointerId" to 0),
                mapOf("source" to 2, "type" to 9, "id" to 1, "x" to 300.0, "y" to 400.0, "pointerType" to 0, "pointerId" to 0),
            ),
            events,
        )
    }

    @Test
    fun aMouseThatMovesWithNoButtonDownIsAMouseMove() {
        val events =
            record(
                Sampling {
                    touchMove = 0
                    touchMoveCallback = 50
                },
                expected = 1,
            ) {
                it.onPointer(mouse(PointerAction.Move, 10.0, 10.0))
                it.onPointer(mouse(PointerAction.Move, 200.0, 300.0))
                // Outside the window nothing is recorded.
                it.onPointer(mouse(PointerAction.Move, 500.0, 300.0))
            }
        assertEquals(1, events.size)
        assertEquals(1, events[0]["source"])
        assertEquals(listOf("positions", "source"), events[0].keys.sorted())
        val positions = events[0].positions()
        assertEquals(listOf(10.0 to 2, 200.0 to 1), positions.map { it["x"] to it["id"] })
        assertTrue(positions.all { (it["timeOffset"] as Long) <= 0 && "pointerId" !in it })
    }

    @Test
    fun betweenTwoPositionsOnlyTheLastPlaceIsKept() {
        // One position a minute: the first is taken, and where the mouse came to rest.
        val events =
            record(
                Sampling {
                    touchMove = 60_000
                    touchMoveCallback = 50
                },
                expected = 1,
            ) {
                for (x in 1..20) it.onPointer(mouse(PointerAction.Move, x * 10.0, 100.0))
            }
        assertEquals(listOf(10.0, 200.0), events.single().positions().map { it["x"] })
        // A press does not lose where the mouse came to rest before it.
        val pressed =
            record(
                Sampling {
                    touchMove = 60_000
                    touchMoveCallback = 60_000
                },
                expected = 2,
            ) {
                for (x in 1..3) it.onPointer(mouse(PointerAction.Move, x * 10.0, 100.0))
                it.onPointer(mouse(PointerAction.Press, 30.0, 100.0))
            }
        assertEquals(listOf(1, 2), pressed.map { it["source"] })
        assertEquals(listOf(10.0, 30.0), pressed[0].positions().map { it["x"] })
    }

    @Test
    fun withTouchMoveOffNoMovementIsRecorded() {
        val events =
            record(
                Sampling {
                    touchMove = null
                    touchMoveCallback = 20
                },
                expected = 2,
            ) {
                it.onPointer(mouse(PointerAction.Move, 10.0, 10.0))
                it.onPointer(mouse(PointerAction.Press, 10.0, 10.0))
                it.onPointer(mouse(PointerAction.Move, 20.0, 10.0))
                it.onPointer(mouse(PointerAction.Release, 20.0, 10.0))
                it.onPointer(mouse(PointerAction.Move, 30.0, 10.0))
            }
        assertEquals(listOf(7, 9), events.map { it["type"] })
    }

    @Test
    fun theWayToAPressAndToAReleaseComesBeforeIt() {
        // Positions would wait a minute: a press and a release do not wait for them.
        val events =
            record(
                Sampling {
                    touchMove = 0
                    touchMoveCallback = 60_000
                },
                expected = 4,
            ) {
                it.onPointer(mouse(PointerAction.Move, 5.0, 5.0))
                it.onPointer(mouse(PointerAction.Press, 10.0, 10.0))
                it.onPointer(mouse(PointerAction.Move, 20.0, 10.0))
                // A pointer that is down is followed out of the window.
                it.onPointer(mouse(PointerAction.Move, 500.0, 10.0))
                it.onPointer(mouse(PointerAction.Release, 500.0, 10.0))
            }
        // The way of a mouse is a mouse move with a button down too, as rrweb records it.
        assertEquals(listOf(1, 2, 1, 2), events.map { it["source"] })
        assertEquals(listOf(20.0 to 2, 500.0 to 1), events[2].positions().map { it["x"] to it["id"] })
        assertEquals(1, events[3]["id"])
    }

    @Test
    fun fingersAreToldApartByTheLowestFreeNumber() {
        val events =
            record(
                Sampling {
                    touchMove = 0
                    touchMoveCallback = 60_000
                },
                expected = 6,
            ) {
                it.onPointer(finger(PointerAction.Press, 7, 10.0, 10.0))
                it.onPointer(finger(PointerAction.Press, 9, 50.0, 50.0))
                it.onPointer(finger(PointerAction.Release, 7, 10.0, 10.0))
                it.onPointer(finger(PointerAction.Press, 11, 10.0, 10.0))
                it.onPointer(finger(PointerAction.Move, 9, 60.0, 50.0))
                it.onPointer(finger(PointerAction.Move, 11, 12.0, 10.0))
                // A finger that is not down is not a mouse: it is not followed.
                it.onPointer(finger(PointerAction.Move, 13, 12.0, 10.0))
                it.onPointer(finger(PointerAction.Release, 9, 60.0, 50.0))
            }
        assertEquals(listOf(2, 2, 2, 2, 6, 2), events.map { it["source"] })
        assertEquals(listOf(0, 1, 0, 0, 1), events.filter { it["source"] == 2 }.map { it["pointerId"] })
        assertTrue(events.filter { it["source"] == 2 }.all { it["pointerType"] == 2 })
        assertEquals(listOf(1, null), events[4].positions().map { it["pointerId"] })
    }

    @Test
    fun aPointerThatIsDownIsCancelledWhenTheAppLeaves() {
        val events =
            record(expected = 3) {
                it.onPointer(mouse(PointerAction.Press, 10.0, 10.0))
                it.background()
                // In the background nothing is recorded.
                it.onPointer(mouse(PointerAction.Release, 10.0, 10.0))
                it.onPointer(mouse(PointerAction.Press, 10.0, 10.0))
            }
        assertEquals(listOf(7, 10, null), events.map { it["type"] })
        assertEquals(6, events[2]["eventType"])
        assertEquals(2, events[1]["id"])
    }

    @Test
    fun interactionsCanBeTurnedOff() {
        val none =
            record(
                Sampling {
                    touchMove = 0
                    touchMoveCallback = 20
                    touchInteraction = false
                },
                expected = 1,
            ) {
                it.onPointer(mouse(PointerAction.Press, 10.0, 10.0))
                it.onPointer(mouse(PointerAction.Move, 20.0, 10.0))
                it.onPointer(mouse(PointerAction.Release, 20.0, 10.0))
            }
        assertEquals(listOf(1), none.map { it["source"] })
        val noEnd =
            record(
                Sampling {
                    touchMove = null
                    touchInteractions = mapOf(TouchInteraction.TouchEnd to false)
                },
                expected = 1,
            ) {
                it.onPointer(mouse(PointerAction.Press, 10.0, 10.0))
                it.onPointer(mouse(PointerAction.Release, 20.0, 10.0))
            }
        assertEquals(listOf(7), noEnd.map { it["type"] })
    }

    @Test
    fun aPressOutsideTheWindowIsNotRecorded() {
        val events =
            record(Sampling { touchMove = null }, expected = 0) {
                it.onPointer(mouse(PointerAction.Press, 500.0, 10.0))
                it.onPointer(mouse(PointerAction.Release, 10.0, 10.0))
            }
        assertEquals(emptyList(), events)
    }

    // specs/format/events.md, "Touch interaction", rule 1
    @Test
    fun theWireframeUnderAPointIsTheFrontmostOneThatShowsThere() {
        val root =
            Wireframe(1, "root").apply {
                width = 400.0
                height = 800.0
            }
        // A list of 400 by 200 at y 100, scrolled by 150, with rows of 50.
        val list =
            Wireframe(2, "view").apply {
                y = 100.0
                width = 400.0
                height = 200.0
                props["scrollY"] = 150.0
                for (row in 0 until 10) {
                    children.add(
                        Wireframe(10 + row, "view").apply {
                            y = row * 50.0
                            width = 400.0
                            height = 50.0
                        },
                    )
                }
            }
        // Two boxes over each other, the later one in front, and a dialog window that reaches out of the root.
        val back =
            Wireframe(3, "view").apply {
                y = 400.0
                width = 100.0
                height = 100.0
            }
        val front =
            Wireframe(4, "view").apply {
                x = 50.0
                y = 400.0
                width = 100.0
                height = 100.0
            }
        val dialog =
            Wireframe(5, "view").apply {
                x = 350.0
                y = 600.0
                width = 200.0
                height = 100.0
            }
        root.children.addAll(listOf(list, back, front, dialog))

        assertEquals(1, HitTest.at(root, 200.0, 50.0))
        // 10 points into the list is 160 points into its content: the fourth row.
        assertEquals(13, HitTest.at(root, 200.0, 110.0))
        // A row that is scrolled out of the list is not under the point below it.
        assertEquals(1, HitTest.at(root, 200.0, 350.0))
        assertEquals(3, HitTest.at(root, 20.0, 450.0))
        assertEquals(4, HitTest.at(root, 75.0, 450.0))
        assertEquals(5, HitTest.at(root, 450.0, 650.0))
        assertNull(HitTest.at(root, 450.0, 50.0))
        assertFalse(HitTest.at(root, 399.0, 799.0) == null)
    }
}
