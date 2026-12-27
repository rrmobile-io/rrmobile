package io.rrmobile.kmp.compose.internal

import androidx.compose.runtime.Composable
import androidx.compose.runtime.tooling.CompositionData
import androidx.compose.runtime.tooling.CompositionGroup
import androidx.compose.ui.InternalComposeUiApi
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.scene.ComposeSceneLayer
import androidx.compose.ui.semantics.SemanticsConfiguration
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.RecordingSession
import kotlinx.coroutines.flow.Flow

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

    /**
     * Where [box] stands in [ancestor]. Where it can be read, no `graphicsLayer` is applied: only
     * the move of a layer that a layout places what is in it in, as Material's carousels do.
     */
    fun offset(
        box: LayoutCoordinates,
        ancestor: LayoutCoordinates,
    ): Offset

    fun holdsNativeView(info: LayoutInfo): Boolean

    /**
     * The native view a node holds, on a target where the platform's own SDK reads native views:
     * iOS. `null` on every other target, and where the view cannot be reached.
     */
    fun nativeView(info: LayoutInfo): Any? = null
}

/** Gives the wireframes of a reader their IDs. Readers that share one never give the same ID twice. */
internal class IdSource {
    private var next = RecordingSession.ROOT_ID + 1

    fun take(): Int = next++
}

/** The native view the node holds, for a target where another SDK reads it. */
internal expect fun nativeViewOf(info: LayoutInfo): Any?

/**
 * True where a new size of the screen makes this SDK begin a full snapshot, so a size is waited
 * for until it stays. False where another SDK records the size and this one hands over changes.
 */
internal expect val SIZE_STARTS_A_SNAPSHOT: Boolean

/** The source of IDs for the reader of a new root composable. */
internal expect fun idSource(): IdSource

/** The recordings that want the readings of [state], one after another, and `null` while none does. */
internal expect fun readerHosts(state: RootState): Flow<ReaderHost?>

/** What the platform shows the root composable in, where the reader's target needs it: the `UIView` on iOS. */
@Composable
internal expect fun platformView(): Any?

/** The whole tree, through [ComposeInternals]. */
internal object FullTree : Tree {
    override val limited: Boolean get() = false

    override fun children(info: LayoutInfo): List<LayoutInfo> = ComposeInternals.children(info)

    override fun semantics(info: LayoutInfo): SemanticsConfiguration? = ComposeInternals.semantics(info)

    override fun modifierNodes(info: LayoutInfo): List<Modifier.Node> = ComposeInternals.modifierNodes(info)

    override fun offset(
        box: LayoutCoordinates,
        ancestor: LayoutCoordinates,
    ): Offset {
        var x = 0f
        var y = 0f
        var current: LayoutCoordinates = box
        var steps = 0
        while (current !== ancestor) {
            val position = ComposeInternals.position(current)
            val moved = ComposeInternals.layerMove(current)
            x += position.x + moved.x
            y += position.y + moved.y
            // A box that is not inside the ancestor, which no reading should meet: Compose's own answer.
            current = current.parentCoordinates ?: return ancestor.localPositionOf(box, Offset.Zero)
            if (++steps > 10_000) break
        }
        return Offset(x, y)
    }

    override fun holdsNativeView(info: LayoutInfo): Boolean = ComposeInternals.holdsNativeView(info)

    override fun nativeView(info: LayoutInfo): Any? =
        try {
            nativeViewOf(info)
        } catch (_: Throwable) {
            // A Compose release that keeps the view elsewhere: the node is a placeholder.
            null
        }
}

/**
 * The tree as Compose's public declarations give it: the composition data Compose publishes for
 * tools names every node a composition made, and each node names its parent. Children come in
 * the order they were composed, which is not always the order they are drawn in, and no node
 * says anything for accessibility, so there is no text.
 */
internal class LimitedTree(
    tables: Collection<CompositionData>,
) : Tree {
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

    private fun collect(
        groups: Iterable<CompositionGroup>,
        seen: MutableSet<LayoutInfo>,
    ) {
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

    override fun offset(
        box: LayoutCoordinates,
        ancestor: LayoutCoordinates,
    ): Offset = ancestor.localPositionOf(box, Offset.Zero)

    override fun holdsNativeView(info: LayoutInfo): Boolean = false
}

/**
 * The set Compose is given for the compositions under the root composable.
 *
 * Compose keeps the set it is given in a hash set of its own, and adds it there again with every
 * composition that starts under the root composable, such as each item of a lazy list. A plain
 * set's hash code is made from what it holds, so it changes with each of those compositions.
 * Kotlin's own hash set, which the web has, then holds the one set once for each of them, and
 * throws when it grows: at the ninth item of a list. This set is equal only to itself, and its
 * hash code never changes, so Compose holds it once.
 */
internal class Tables private constructor(
    private val held: MutableSet<CompositionData>,
) : MutableSet<CompositionData> by held {
    constructor() : this(LinkedHashSet())

    private val identity = Any()

    override fun equals(other: Any?): Boolean = other === this

    override fun hashCode(): Int = identity.hashCode()

    override fun toString(): String = held.toString()
}

/** Finds the trees on screen: the one the root composable is in, and each dialog and popup opened under it. */
internal class Roots(
    given: MutableSet<CompositionData>? = null,
) {
    /** Compose adds every composition under the root composable here, and takes none away. */
    val tables: MutableSet<CompositionData> = given ?: Tables()
    private val own = given == null
    private val firstNode = HashMap<CompositionData, LayoutInfo>()
    private val empty = HashMap<CompositionData, Int>()

    /** The composition that each tree of the last [tops] was first found through: a dialog's own. */
    private val tableOf = HashMap<LayoutInfo, CompositionData>()

    /** The layer Compose shows a dialog or a popup in, by its composition, or [NO_LAYER]. */
    private val layers = HashMap<CompositionData, Any>()

    /**
     * The top node of each tree, the main one first and then in the order they were opened.
     * Compositions that are gone are forgotten, so that the set does not grow for ever.
     */
    fun tops(main: LayoutInfo?): List<LayoutInfo> {
        val tops = LinkedHashSet<LayoutInfo>()
        if (main != null) tops.add(main)
        val known = HashMap<LayoutInfo, LayoutInfo>()
        val gone = ArrayList<CompositionData>()
        tableOf.clear()
        for (table in tables) {
            var node = firstNode[table]
            if (node == null || !node.isAttached) {
                node =
                    try {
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
            val top = top(node, known)
            tops.add(top)
            if (top !in tableOf) tableOf[top] = table
        }
        for (table in gone) {
            // A set that a tool gave is the tool's: nothing is taken out of it.
            if (own) tables.remove(table)
            empty.remove(table)
            layers.remove(table)
        }
        return tops.toList()
    }

    /**
     * The scrim Compose draws behind the dialog whose tree has [top], or `null` when it draws
     * none, as for a popup. Compose keeps the scrim as a color of the dialog's layer and draws
     * it itself, outside every tree: the color is read, and no pixel. The layer is found among
     * what the dialog's composition remembers, once for each dialog.
     */
    @OptIn(InternalComposeUiApi::class)
    fun scrim(top: LayoutInfo): Color? {
        val table = tableOf[top] ?: return null
        return try {
            val layer = layers.getOrPut(table) { layer(table.compositionGroups) ?: NO_LAYER }
            (layer as? ComposeSceneLayer)?.scrimColor
        } catch (_: Throwable) {
            // A Compose release that keeps its layers another way: the dialog has no scrim in the recording.
            layers[table] = NO_LAYER
            null
        }
    }

    /** The first layer among what the groups remember: a composition's own comes before one that is opened inside it. */
    @OptIn(InternalComposeUiApi::class)
    private fun layer(groups: Iterable<CompositionGroup>): ComposeSceneLayer? {
        for (group in groups) {
            for (item in group.data) if (item is ComposeSceneLayer) return item
            layer(group.compositionGroups)?.let { return it }
        }
        return null
    }

    private fun find(groups: Iterable<CompositionGroup>): LayoutInfo? {
        for (group in groups) {
            val info = group.node as? LayoutInfo
            if (info != null && info.isAttached) return info
            find(group.compositionGroups)?.let { return it }
        }
        return null
    }

    private fun top(
        node: LayoutInfo,
        known: MutableMap<LayoutInfo, LayoutInfo>,
    ): LayoutInfo {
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
        val NO_LAYER = Any()
    }
}
