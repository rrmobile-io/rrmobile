package io.rrmobile.kmp

import io.rrmobile.kmp.internal.Differ
import io.rrmobile.kmp.internal.Sampler
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

/**
 * Scrolls, input values, focus and blur, as `sampling` has them (specs/platforms/kmp.md, "How the
 * UI is observed", rules 3 and 4; specs/platforms/android.md, "How the UI is observed", rules 3 to 5).
 */
@OptIn(RRMobileInternalApi::class)
class SamplerTest {
    private fun screen(
        text: String = "",
        focused: Boolean = false,
        slider: Double = 0.0,
        checked: Boolean = false,
        scrollY: Double = 0.0,
        withField: Boolean = true,
    ): Wireframe =
        Wireframe(1, "root").apply {
            children.add(
                Wireframe(2, "view").apply {
                    props["scrollY"] = scrollY
                    if (withField) {
                        children.add(
                            Wireframe(3, "input").apply {
                                props["inputType"] = "text"
                                props["value"] = text
                                this.focused = focused
                            },
                        )
                    }
                    children.add(Wireframe(4, "slider").apply { props["value"] = slider })
                    children.add(Wireframe(5, "switch").apply { props["checked"] = checked })
                },
            )
        }

    private fun sources(events: List<Map<String, Any?>>): List<Any?> =
        events.map { event ->
            when (event["source"]) {
                2 -> if (event["type"] == 5) "focus ${event["id"]}" else "blur ${event["id"]}"
                3 -> "scroll ${event["id"]} ${event["y"]}"
                else -> "input ${event["id"]} ${event["text"]} ${event["isChecked"]}"
            }
        }

    @Test
    fun anInputThatGainsOrLosesFocusIsAFocusOrABlur() {
        val sampler = Sampler(Sampling())
        val gained = Differ.diff(screen(), screen(focused = true))
        assertEquals(listOf(3), gained.focused)
        assertTrue(gained.blurred.isEmpty())
        assertTrue(!gained.hasUiChange, "focus is no UI change")
        assertEquals(listOf<Any?>("focus 3"), sources(sampler.take(gained, 1_000)))
        assertEquals(
            mapOf<String, Any?>("source" to 2, "type" to 5, "id" to 3),
            Sampler(Sampling()).take(gained, 1_000).single(),
        )
        assertEquals(listOf<Any?>("blur 3"), sources(sampler.take(Differ.diff(screen(focused = true), screen()), 2_000)))
        // An input that leaves the screen with the focus lost it.
        assertEquals(listOf(3), Differ.diff(screen(focused = true), screen(withField = false)).blurred)
    }

    @Test
    fun focusAndBlurCanBeLeftOut() {
        val gained = Differ.diff(screen(), screen(focused = true))
        assertTrue(Sampler(Sampling { touchInteraction = false }).take(gained, 0).isEmpty())
        assertTrue(Sampler(Sampling { touchInteractions = mapOf(TouchInteraction.Focus to false) }).take(gained, 0).isEmpty())
    }

    @Test
    fun withAllEveryValueIsEmittedAsItIsRead() {
        val sampler = Sampler(Sampling())
        val changes = Differ.diff(screen(focused = true), screen("a", focused = true, slider = 0.5, checked = true))
        assertEquals(listOf<Any?>("input 3 a false", "input 4 0.5 false", "input 5  true"), sources(sampler.take(changes, 0)))
        assertNull(sampler.nextDue)
    }

    @Test
    fun withLastATextWaitsForTheBlurAndASliderUntilItRests() {
        val sampler = Sampler(Sampling { input = InputSampling.Last })
        val typed = Differ.diff(screen(focused = true), screen("a", focused = true, slider = 0.5, checked = true))
        // A switch has no editing to wait for.
        assertEquals(listOf<Any?>("input 5  true"), sources(sampler.take(typed, 1_000)))
        assertEquals(1_300L, sampler.nextDue)
        assertTrue(sampler.due(1_200, { true }).isEmpty())
        // The slider moves again, and rests from then on.
        val moved =
            Differ
                .diff(screen("a", focused = true, slider = 0.5, checked = true), screen("ab", focused = true, slider = 0.7, checked = true))
        assertTrue(sampler.take(moved, 1_200).isEmpty())
        assertEquals(1_500L, sampler.nextDue)
        assertEquals(listOf<Any?>("input 4 0.7 false"), sources(sampler.due(1_500, { true })))
        assertNull(sampler.nextDue)
        // The text goes out when the field loses focus, just before the blur, with its last value.
        val left = Differ.diff(screen("ab", focused = true, slider = 0.7, checked = true), screen("ab", slider = 0.7, checked = true))
        assertEquals(listOf<Any?>("input 3 ab false", "blur 3"), sources(sampler.take(left, 2_000)))
    }

    @Test
    fun whatWaitedForAWireframeThatLeftIsDropped() {
        val sampler = Sampler(Sampling { input = InputSampling.Last })
        sampler.take(Differ.diff(screen(), screen(slider = 0.5)), 1_000)
        assertTrue(sampler.due(2_000, { false }).isEmpty())
        assertNull(sampler.nextDue)
    }

    @Test
    fun aScrollIsEmittedAtMostOncePerSamplingScrollAndTheLastOneIsKept() {
        val sampler = Sampler(Sampling { scroll = 100 })
        assertEquals(listOf<Any?>("scroll 2 10.0"), sources(sampler.take(Differ.diff(screen(), screen(scrollY = 10.0)), 1_000)))
        assertTrue(sampler.take(Differ.diff(screen(scrollY = 10.0), screen(scrollY = 20.0)), 1_040).isEmpty())
        assertTrue(sampler.take(Differ.diff(screen(scrollY = 20.0), screen(scrollY = 30.0)), 1_080).isEmpty())
        assertEquals(1_100L, sampler.nextDue)
        assertEquals(listOf<Any?>("scroll 2 30.0"), sources(sampler.due(1_100, { true })))
        assertNull(sampler.nextDue)
    }

    @Test
    fun aFullSnapshotOwesNothingOlder() {
        val sampler = Sampler(Sampling { input = InputSampling.Last })
        sampler.take(Differ.diff(screen(focused = true), screen("a", focused = true, slider = 0.5)), 1_000)
        sampler.reset()
        assertNull(sampler.nextDue)
        assertEquals(
            listOf<Any?>("blur 3"),
            sources(sampler.take(Differ.diff(screen("a", focused = true, slider = 0.5), screen("a", slider = 0.5)), 2_000)),
        )
    }
}
