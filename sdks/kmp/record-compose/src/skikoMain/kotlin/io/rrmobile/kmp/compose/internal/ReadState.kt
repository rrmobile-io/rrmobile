package io.rrmobile.kmp.compose.internal

import androidx.compose.ui.layout.LayoutInfo
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.Privacy
import io.rrmobile.kmp.internal.Wireframe

// The boxes of a node that have a wireframe of their own, by the number that is a part of its ID.
// The boxes of a node's modifiers count from 0, its shapes from [EXTRA_PART], its drawings from [DRAWING_PART].

internal const val PICTURE_PART = 900
internal const val SCRIM_PART = 901
internal const val LOOK_PART = 902
internal const val FIELD_PART = 903
internal const val EXTRA_PART = 1000
internal const val DRAWING_PART = 2000

/**
 * What the parts of one [Reader] share: the tree, the privacy rules and the scale of the reading
 * that is being made, and the IDs its wireframes are given.
 */
internal class ReadState(
    private val source: IdSource,
) {
    /** Wireframe IDs by node and by box of that node. A node keeps its ID for as long as Compose keeps the node. */
    private val ids = HashMap<Long, Int>()
    var live = HashSet<Long>()
        private set

    var tree: Tree = FullTree
        private set
    lateinit var privacy: Privacy
        private set

    /** The option `maxDrawingLength` of the recording this is read for. */
    var longestDrawing = RecordOptions().maxDrawingLength

    /** How many pixels a point is. */
    var scale = 1f

    /** The images of this reading that hold a drawing made in code: they show more than a picture does. */
    var drawnImages = HashSet<Wireframe>()
        private set

    /** The IDs asked for while a progress indicator is read, or `null` outside one. */
    var capture: ArrayList<Long>? = null

    /** A reading starts. */
    fun begin(
        tree: Tree,
        privacy: Privacy,
    ) {
        this.tree = tree
        this.privacy = privacy
        live = HashSet()
        drawnImages = HashSet()
        capture = null
    }

    /** The reading is made: a node that it did not reach gives its IDs back. */
    fun end() {
        ids.keys.retainAll(live)
    }

    fun id(
        info: LayoutInfo,
        part: Int,
    ): Int {
        val key = (info.semanticsId.toLong() shl 12) or part.toLong()
        live.add(key)
        capture?.add(key)
        return ids.getOrPut(key) { source.take() }
    }
}
