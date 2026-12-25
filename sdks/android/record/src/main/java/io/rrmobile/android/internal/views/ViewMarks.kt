package io.rrmobile.android.internal.views

import android.os.Build
import android.util.SparseArray
import android.view.View
import io.rrmobile.android.R
import io.rrmobile.android.internal.PrivacyRules

/**
 * Reads what a developer put on an Android view for the recorder: the four privacy markers, the
 * identifier and the image URL (feature spec 007, rules 35 to 39), and the identifiers React
 * Native gives a view (feature spec 010, rules 12 to 16). Main thread only.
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
        // React Native sets the plain tag to the view's testID too: that one holds no markers
        // (feature spec 010, rule 14).
        if (tag is String && tag.indexOf("rr-") >= 0 && tag != testId(view)) markers = markers or words.getOrPut(tag) { wordsOf(tag) }
        return markers
    }

    private fun keyed(
        view: View,
        key: Int,
    ): Boolean {
        val value = view.getTag(key) ?: return false
        if (value == false) return false
        // A tag set in a layout arrives as text.
        return !(value is CharSequence && value.toString().equals("false", ignoreCase = true))
    }

    /**
     * The view's identifier: the one given with `rrIdentifier` or the keyed tag `rr_identifier`
     * (rule 38), or else a React Native view's `testID`, or else its `nativeID` (feature spec
     * 010, rule 16), or else the name of its `android:id` in the app's resources (rule 37). An ID of
     * the platform itself, such as `android:id/content`, and an ID with no name are none.
     */
    fun identifier(view: View): String? {
        val given = view.getTag(R.id.rr_identifier)
        if (given is CharSequence && given.isNotEmpty()) return given.toString()
        // A React Native view's identifiers come after the SDK's own (feature spec 010, rule 16).
        // Its `id` is React Native's tag for it, a small number that is no resource ID: the
        // check below leaves it out without asking the resources.
        testId(view)?.let { return it }
        nativeId(view)?.let { return it }
        val id = view.id
        // An ID from resources carries its package in the top byte: 1 is Android itself, and 0 is
        // an ID made at run time, which has no name.
        if (id == View.NO_ID || id ushr 24 <= 1) return null
        val known = names.get(id)
        if (known != null) return known.ifEmpty { null }
        val name =
            try {
                val resources = view.resources
                if (resources.getResourcePackageName(id) == "android") "" else resources.getResourceEntryName(id).orEmpty()
            } catch (_: Throwable) {
                // No resource has this ID. It is not asked for again.
                ""
            }
        names.put(id, name)
        return name.ifEmpty { null }
    }

    /**
     * What the selectors and keywords say about every identifier of [view] but [first], the one
     * [identifier] gave: a React Native view has its `testID` and its `nativeID`, and a selector
     * or a keyword that matches either one holds for the view (feature spec 010, rules 12 and
     * 16). Bits of [PrivacyRules]; 0 in an app with no React Native.
     */
    fun otherFlags(
        view: View,
        first: String?,
        rules: PrivacyRules,
    ): Int {
        if (!react(view)) return 0
        var flags = 0
        val test = testId(view)
        if (test != null && test != first) flags = flags or rules.flags(test)
        val native = nativeId(view)
        if (native != null && native != first && native != test) flags = flags or rules.flags(native)
        return flags
    }

    /** The keys of React Native's two identifiers in the app's resources, 0 for one it lacks (feature spec 010, rule 13). */
    private var testIdKey = UNKNOWN
    private var nativeIdKey = UNKNOWN

    /** True in an app that has React Native: its resources hold the keys of the two identifiers. */
    private fun react(view: View): Boolean {
        if (testIdKey == UNKNOWN) {
            testIdKey = key(view, "react_test_id")
            nativeIdKey = key(view, "view_tag_native_id")
        }
        return testIdKey != 0 || nativeIdKey != 0
    }

    /** The view's `testID`: its tag under React Native's ID `react_test_id` (feature spec 010, rule 13). */
    fun testId(view: View): String? =
        if (react(view) && testIdKey != 0) (view.getTag(testIdKey) as? CharSequence)?.toString()?.ifEmpty { null } else null

    /**
     * The view's `nativeID`: its tag under `view_tag_native_id`. One made only of digits is not read:
     * Reanimated gives its animated views a number of its own as their `nativeID` (feature spec 010, rule 12).
     */
    fun nativeId(view: View): String? {
        if (!react(view) || nativeIdKey == 0) return null
        val id = (view.getTag(nativeIdKey) as? CharSequence)?.toString() ?: return null
        return id.takeUnless { it.all { char -> char in '0'..'9' } }
    }

    /**
     * The ID of the resource [name] of the type `id`, or 0. React Native's resources are merged
     * into the app's, in the package the recorder's own resources are in.
     */
    private fun key(
        view: View,
        name: String,
    ): Int =
        try {
            val resources = view.resources
            val app = resources.getResourcePackageName(R.id.rr_identifier)
            resources.getIdentifier(name, "id", app).takeIf { it != 0 } ?: resources.getIdentifier(name, "id", view.context.packageName)
        } catch (_: Throwable) {
            0
        }

    /** The address the image URL marker gives (rule 36), or null. */
    fun imageUrl(view: View): String? = (view.getTag(R.id.rr_image_url) as? CharSequence)?.toString()?.ifEmpty { null }

    /** True for a view that Android itself marks as sensitive, on Android 15 and newer (rule 39). */
    fun sensitive(view: View): Boolean = Build.VERSION.SDK_INT >= 35 && view.contentSensitivity == View.CONTENT_SENSITIVITY_SENSITIVE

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

        private const val UNKNOWN = -1

        const val BLOCK = 1
        const val IGNORE = 2
        const val MASK = 4
        const val UNMASK = 8
    }
}
