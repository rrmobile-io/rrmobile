package io.rrmobile.android.internal

import io.rrmobile.android.InputKind
import io.rrmobile.android.internal.events.GuestTree

/**
 * One view as the tree walk read it, on the main thread. Positions and sizes are in points (dp),
 * rounded to one decimal place. Text, values and image addresses are still as the app shows
 * them: [Masker] applies the privacy rules on the background thread and makes the [Node] that
 * goes into an event.
 */
@RRMobileInternalApi
public class Wireframe(
    public var id: Int,
    public var type: String,
    public var x: Float,
    public var y: Float,
    public var width: Float,
    public var height: Float,
) {
    public var identifier: String? = null
    public var style: MutableMap<String, Any?>? = null
    public var children: MutableList<Wireframe>? = null

    /** The text of a text wireframe. */
    public var text: String? = null
    public var lineBreaks: List<Int>? = null
    public var spans: List<Map<String, Any?>>? = null

    /** The places among a text's letters that hold other wireframes, such as an icon. */
    public var inline: List<InlineBox>? = null

    /** The value of an input. */
    public var value: String? = null

    /** The address of a network image. */
    public var src: String? = null

    /** Every other property of the wireframe's type, written into the event as it is. */
    public var props: LinkedHashMap<String, Any?>? = null

    // The rest never reaches an event.

    /**
     * Where the view is, for finding the wireframe under a finger on the main thread: an Android
     * view, a [ViewPart] of one, or the coordinates of a Compose box. [TreeWalker.contains] reads it.
     */
    public var box: Any? = null

    /** The Android view or Compose node this wireframe stands for, where it stands for one. */
    public var source: Any? = null

    /**
     * The guest that draws inside this view, for the native view that shows Flutter (feature
     * spec 012, rule 20). What the guest shows is not read here: the guest hands it over.
     */
    public var guest: Any? = null

    /**
     * The native views inside what [guest] shows, as this reading found them: each with the ID of
     * the guest's wireframe it belongs in (feature spec 012, rule 33).
     */
    public var natives: List<NativeWireframe>? = null

    /**
     * The identifier of the view this wireframe is a part of, when the view's own wireframe is
     * another one: the text of a button belongs to the button. The app's mask functions see it.
     */
    public var ownerIdentifier: String? = null

    /** True for an image whose drawing was made in code, as opposed to a picture. */
    public var drawn: Boolean = false

    /**
     * The whole text of a text the device cut short, or that leaves places for other views.
     * [text] is then what the screen showed.
     */
    public var wholeText: String? = null

    /** Where a text leaves places for other views. The tree walk fills [inline] from them. */
    public var slots: List<InlineSlot>? = null

    /**
     * The outlines of a text's letters, for a text written only in the letters of an icon font:
     * unless the text is masked, it is recorded as this drawing (feature spec 007, rule 44).
     */
    public var glyphs: Glyphs? = null

    /** One of [MASK_DEFAULT], [MASK_ALWAYS] and [MASK_NEVER]. */
    public var mask: Int = MASK_DEFAULT

    /**
     * True for a text that repeats what was typed in the input around it. It is masked with the
     * built-in mask: the app's functions are written for a whole value, and one that leaves the last
     * sign would leave every box of a code.
     */
    public var typed: Boolean = false

    /** Changes to this input's value are not recorded. */
    public var ignored: Boolean = false
    public var focused: Boolean = false
    public var inputKind: InputKind? = null
    public var password: Boolean = false

    public fun add(child: Wireframe) {
        (children ?: ArrayList<Wireframe>().also { children = it }).add(child)
    }

    public fun put(
        key: String,
        value: Any?,
    ) {
        (props ?: LinkedHashMap<String, Any?>().also { props = it })[key] = value
    }

    /** True when this wireframe, or one inside it, is a text or an input. */
    public fun hasText(): Boolean {
        if (type == TYPE_TEXT || type == TYPE_INPUT) return true
        val list = children ?: return false
        for (child in list) if (child.hasText()) return true
        return false
    }

    @RRMobileInternalApi
    public companion object {
        public const val TYPE_ROOT: String = "root"
        public const val TYPE_VIEW: String = "view"
        public const val TYPE_TEXT: String = "text"
        public const val TYPE_INPUT: String = "input"
        public const val TYPE_CHECKBOX: String = "checkbox"
        public const val TYPE_RADIO: String = "radio"
        public const val TYPE_SWITCH: String = "switch"
        public const val TYPE_SLIDER: String = "slider"
        public const val TYPE_PROGRESS: String = "progress"
        public const val TYPE_IMAGE: String = "image"
        public const val TYPE_PLACEHOLDER: String = "placeholder"

        /** A web view whose page is recorded (feature 004). The page comes in web page events. */
        public const val TYPE_WEB: String = "web"

        /** Mask a text when a pattern matches it. */
        public const val MASK_DEFAULT: Int = 0
        public const val MASK_ALWAYS: Int = 1
        public const val MASK_NEVER: Int = 2
    }
}

/**
 * The letters of an icon as a drawing: how far its box starts from the text's, [left] and [top],
 * its size, all in points, and the [vector] of the letters' outlines in their colors.
 */
@RRMobileInternalApi
public class Glyphs(
    public val left: Float,
    public val top: Float,
    public val width: Float,
    public val height: Float,
    public val vector: Map<String, Any?>,
)

/** A native view inside what a guest shows: what was read of it, and the guest's wireframe it belongs in. */
@RRMobileInternalApi
public class NativeWireframe(
    public val anchor: Long,
    public val wireframe: Wireframe,
)

/** The same after masking. */
internal class NativeNode(
    val anchor: Long,
    val node: Node,
)

/**
 * One wireframe as it goes into an event, as specs/format/wireframes.md defines it. Made on the
 * background thread, after masking, and never changed afterwards.
 */
internal class Node(
    val id: Int,
    val type: String,
    /** Every property except `id`, `type` and `children`, in the order it is written. */
    val props: Map<String, Any?>,
    val children: List<Node>,
    val ignored: Boolean,
    val focused: Boolean,
) {
    /**
     * The host's copy of what a guest shows inside this wireframe, for the view that shows
     * Flutter (feature spec 012, rule 20). Set once, when the node is made. The copy changes
     * with what the guest hands over, and is not compared by [Differ]: the guest's changes are
     * emitted as they arrive.
     */
    var guest: GuestTree? = null

    /**
     * The native views inside what [guest] shows, as this reading found them. They are not among
     * [children]: each goes into the guest's subtree, under the wireframe that stands for it
     * (feature spec 012, rule 33).
     */
    var natives: List<NativeNode>? = null

    /** The JSON shape, with everything inside it. */
    fun toMap(): Map<String, Any?> {
        val map = LinkedHashMap<String, Any?>(props.size + 3)
        map["id"] = id
        map["type"] = type
        map.putAll(props)
        val inside = guest?.toMap()
        if (inside != null) {
            map["children"] = children.map { it.toMap() } + inside
        } else if (children.isNotEmpty()) {
            map["children"] = children.map { it.toMap() }
        }
        return map
    }
}
