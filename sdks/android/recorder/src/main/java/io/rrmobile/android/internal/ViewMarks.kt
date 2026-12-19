package io.rrmobile.android.internal

import android.os.Build
import android.util.SparseArray
import android.view.View
import io.rrmobile.android.R

/**
 * Reads what a developer put on an Android view for the recorder: the four privacy markers, the
 * identifier and the image URL (feature spec 007, rules 35 to 39). Main thread only.
 */
internal class ViewMarks {
    /** The name of each resource ID that was looked up. An empty name is an ID with none. */
    private val names = SparseArray<String>()

    /** The markers in each tag string that held one. Few strings do, so this stays small. */
    private val words = HashMap<String, Int>()

    /**
     * Which of [BLOCK], [IGNORE], [MASK] and [UNMASK] [view] carries. A marker is a keyed tag with
     * any value but `false`, or a word of the view's own tag when that is a string (rule 35).
     */
    fun markers(view: View): Int {
        var markers = 0
        if (keyed(view, R.id.rr_block)) markers = markers or BLOCK
        if (keyed(view, R.id.rr_ignore)) markers = markers or IGNORE
        if (keyed(view, R.id.rr_mask)) markers = markers or MASK
        if (keyed(view, R.id.rr_unmask)) markers = markers or UNMASK
        val tag = view.tag
        if (tag is String && tag.indexOf("rr-") >= 0) markers = markers or words.getOrPut(tag) { wordsOf(tag) }
        return markers
    }

    private fun keyed(view: View, key: Int): Boolean {
        val value = view.getTag(key) ?: return false
        if (value == false) return false
        // A tag set in a layout arrives as text.
        return !(value is CharSequence && value.toString().equals("false", ignoreCase = true))
    }

    /**
     * The view's identifier: the one given with `rrIdentifier` or the keyed tag `rr_identifier`
     * (rule 38), or else the name of its `android:id` in the app's resources (rule 37). An ID of
     * the platform itself, such as `android:id/content`, and an ID with no name are none.
     */
    fun identifier(view: View): String? {
        val given = view.getTag(R.id.rr_identifier)
        if (given is CharSequence && given.isNotEmpty()) return given.toString()
        val id = view.id
        // An ID from resources carries its package in the top byte: 1 is Android itself, and 0 is
        // an ID made at run time, which has no name.
        if (id == View.NO_ID || id ushr 24 <= 1) return null
        val known = names.get(id)
        if (known != null) return known.ifEmpty { null }
        val name = try {
            val resources = view.resources
            if (resources.getResourcePackageName(id) == "android") "" else resources.getResourceEntryName(id).orEmpty()
        } catch (_: Throwable) {
            // No resource has this ID. It is not asked for again.
            ""
        }
        names.put(id, name)
        return name.ifEmpty { null }
    }

    /** The address the image URL marker gives (rule 36), or null. */
    fun imageUrl(view: View): String? = (view.getTag(R.id.rr_image_url) as? CharSequence)?.toString()?.ifEmpty { null }

    /** True for a view that Android itself marks as sensitive, on Android 15 and newer (rule 39). */
    fun sensitive(view: View): Boolean =
        Build.VERSION.SDK_INT >= 35 && view.contentSensitivity == View.CONTENT_SENSITIVITY_SENSITIVE

    companion object {
        /** The markers among the words of a tag: `rr-block`, `rr-ignore`, `rr-mask` and `rr-unmask`, separated by white space. */
        fun wordsOf(tag: String): Int {
            var markers = 0
            for (word in tag.split(' ', '\t', '\n')) {
                when (word) {
                    "rr-block" -> markers = markers or BLOCK
                    "rr-ignore" -> markers = markers or IGNORE
                    "rr-mask" -> markers = markers or MASK
                    "rr-unmask" -> markers = markers or UNMASK
                }
            }
            return markers
        }

        const val BLOCK = 1
        const val IGNORE = 2
        const val MASK = 4
        const val UNMASK = 8
    }
}
