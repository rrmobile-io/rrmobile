package io.rrmobile.kmp.compose.internal

import androidx.compose.runtime.tooling.CompositionData
import androidx.compose.runtime.tooling.CompositionGroup
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.semantics.SemanticsConfiguration

/** How the reader reaches the tree: through Compose's internal declarations, or without them. */
internal interface Tree {
    /** True when the tree is read with public declarations only (feature spec 013, rule 7). */
    val limited: Boolean

    /** The children of a node, back to front. */
    fun children(info: LayoutInfo): List<LayoutInfo>

    /** What the node says for accessibility, or `null` where that cannot be read. */
    fun semantics(info: LayoutInfo): SemanticsConfiguration?

    /** The modifier nodes that go with `info.getModifierInfo()`, or `null` where they cannot be read. */
    fun modifierNodes(info: LayoutInfo): List<Modifier.Node>?

    /** Where [box] stands in [ancestor], with no graphics layer applied where that can be read. */
    fun offset(box: LayoutCoordinates, ancestor: LayoutCoordinates): Offset

    fun holdsNativeView(info: LayoutInfo): Boolean
}

/** The whole tree, through [ComposeInternals]. */
internal object FullTree : Tree {
    override val limited: Boolean get() = false

    override fun children(info: LayoutInfo): List<LayoutInfo> = ComposeInternals.children(info)

    override fun semantics(info: LayoutInfo): SemanticsConfiguration? = ComposeInternals.semantics(info)

    override fun modifierNodes(info: LayoutInfo): List<Modifier.Node> = ComposeInternals.modifierNodes(info)

    override fun offset(box: LayoutCoordinates, ancestor: LayoutCoordinates): Offset {
        var x = 0f
        var y = 0f
        var current: LayoutCoordinates = box
        var steps = 0
        while (current !== ancestor) {
            val position = ComposeInternals.position(current)
            x += position.x
            y += position.y
            // A box that is not inside the ancestor, which no reading should meet: Compose's own answer.
            current = current.parentCoordinates ?: return ancestor.localPositionOf(box, Offset.Zero)
            if (++steps > 10_000) break
        }
        return Offset(x, y)
    }

    override fun holdsNativeView(info: LayoutInfo): Boolean = ComposeInternals.holdsNativeView(info)
}

/**
 * The tree as Compose's public declarations give it: the composition data Compose publishes for
 * tools names every node a composition made, and each node names its parent. Children come in
 * the order they were composed, which is not always the order they are drawn in, and no node
 * says anything for accessibility, so there is no text.
 */
internal class LimitedTree(tables: Collection<CompositionData>) : Tree {
    private val byParent = HashMap<LayoutInfo, ArrayList<LayoutInfo>>()

    init {
        val seen = HashSet<LayoutInfo>()
        for (table in tables) {
            try {
                collect(table.compositionGroups, seen)
            } catch (_: Throwable) {
                // A composition that is changing while it is read: its nodes are found next time.
            }
        }
    }

    private fun collect(groups: Iterable<CompositionGroup>, seen: MutableSet<LayoutInfo>) {
        for (group in groups) {
            val info = group.node as? LayoutInfo
            if (info != null && info.isAttached && seen.add(info)) {
                val parent = info.parentInfo
                if (parent != null) byParent.getOrPut(parent) { ArrayList() }.add(info)
            }
            collect(group.compositionGroups, seen)
        }
    }

    override val limited: Boolean get() = true

    override fun children(info: LayoutInfo): List<LayoutInfo> = byParent[info] ?: emptyList()

    override fun semantics(info: LayoutInfo): SemanticsConfiguration? = null

    override fun modifierNodes(info: LayoutInfo): List<Modifier.Node>? = null

    override fun offset(box: LayoutCoordinates, ancestor: LayoutCoordinates): Offset = ancestor.localPositionOf(box, Offset.Zero)

    override fun holdsNativeView(info: LayoutInfo): Boolean = false
}

/** Finds the trees on screen: the one the root composable is in, and each dialog and popup opened under it. */
internal class Roots(given: MutableSet<CompositionData>? = null) {
    /** Compose adds every composition under the root composable here, and takes none away. */
    val tables: MutableSet<CompositionData> = given ?: LinkedHashSet()
    private val own = given == null
    private val firstNode = HashMap<CompositionData, LayoutInfo>()
    private val empty = HashMap<CompositionData, Int>()

    /**
     * The top node of each tree, the main one first and then in the order they were opened.
     * Compositions that are gone are forgotten, so that the set does not grow for ever.
     */
    fun tops(main: LayoutInfo?): List<LayoutInfo> {
        val tops = LinkedHashSet<LayoutInfo>()
        if (main != null) tops.add(main)
        val known = HashMap<LayoutInfo, LayoutInfo>()
        val gone = ArrayList<CompositionData>()
        for (table in tables) {
            var node = firstNode[table]
            if (node == null || !node.isAttached) {
                node = try {
                    find(table.compositionGroups)
                } catch (_: Throwable) {
                    null
                }
                if (node == null) {
                    val had = firstNode.remove(table) != null
                    val misses = (empty[table] ?: 0) + 1
                    empty[table] = misses
                    if (had || misses > EMPTY_READINGS) gone.add(table)
                    continue
                }
                firstNode[table] = node
                empty.remove(table)
            }
            tops.add(top(node, known))
        }
        for (table in gone) {
            // A set that a tool gave is the tool's: nothing is taken out of it.
            if (own) tables.remove(table)
            empty.remove(table)
        }
        return tops.toList()
    }

    private fun find(groups: Iterable<CompositionGroup>): LayoutInfo? {
        for (group in groups) {
            val info = group.node as? LayoutInfo
            if (info != null && info.isAttached) return info
            find(group.compositionGroups)?.let { return it }
        }
        return null
    }

    private fun top(node: LayoutInfo, known: MutableMap<LayoutInfo, LayoutInfo>): LayoutInfo {
        val path = ArrayList<LayoutInfo>()
        var current = node
        var top: LayoutInfo
        while (true) {
            val found = known[current]
            if (found != null) {
                top = found
                break
            }
            path.add(current)
            val parent = current.parentInfo
            if (parent == null) {
                top = current
                break
            }
            current = parent
        }
        for (step in path) known[step] = top
        return top
    }

    private companion object {
        const val EMPTY_READINGS = 50
    }
}
