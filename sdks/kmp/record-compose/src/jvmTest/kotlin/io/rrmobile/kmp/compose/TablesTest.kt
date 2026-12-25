package io.rrmobile.kmp.compose

import androidx.compose.runtime.tooling.CompositionData
import androidx.compose.runtime.tooling.CompositionGroup
import io.rrmobile.kmp.compose.internal.Roots
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotEquals
import kotlin.test.assertTrue

/**
 * The set of compositions the root composable gives Compose. Compose keeps that set in a hash set
 * and adds it again with every composition under the root, so its hash code must not change with
 * what it holds: Kotlin's own hash set, on the web, throws when it does.
 */
class TablesTest {
    private fun composition() =
        object : CompositionData {
            override val compositionGroups: Iterable<CompositionGroup> = emptyList()
            override val isEmpty: Boolean = true
        }

    @Test
    fun theHashCodeDoesNotChangeWithWhatTheSetHolds() {
        val tables = Roots().tables
        val before = tables.hashCode()
        repeat(20) { tables.add(composition()) }
        assertEquals(20, tables.size)
        assertEquals(before, tables.hashCode())
    }

    @Test
    fun aHashSetHoldsItOnceHoweverOftenItIsAdded() {
        val tables = Roots().tables
        val kept = HashSet<MutableSet<CompositionData>>()
        // What Compose does as the items of a lazy list are composed: the composition joins the
        // set, and the set is recorded again.
        repeat(20) {
            tables.add(composition())
            kept.add(tables)
        }
        assertEquals(1, kept.size)
        assertTrue(tables in kept)
    }

    @Test
    fun twoRootsHaveSetsThatAreNotEqual() {
        assertNotEquals(Roots().tables, Roots().tables)
    }

    @Test
    fun aSetThatAToolGaveIsUsedAsItIs() {
        val given = LinkedHashSet<CompositionData>()
        assertTrue(Roots(given).tables === given)
    }
}
