package io.rrmobile.kmp.uploader

import java.io.File
import java.util.UUID
import java.util.prefs.Preferences

/**
 * Where the uploader keeps the visitor ID on the desktop, across starts of the app
 * (specs/platforms/kmp.md, "Uploader"). The app says where, because a desktop app has no
 * private storage of its own. It is read, and made, only with `includePii`.
 */
public class VisitorStore private constructor(
    private val read: () -> String?,
    private val write: (String) -> Unit,
) {
    /** The visitor ID: the one that is kept, or a new one, which is then kept. Throws when the place cannot be used. */
    internal fun visitor(): String {
        read()?.trim()?.takeIf { SHAPE.matches(it) }?.let { return it }
        return UUID.randomUUID().toString().also(write)
    }

    public companion object {
        private val SHAPE = Regex("[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}")
        private const val KEY = "visitor"
        private const val FILE = "rrmobile-visitor"

        /**
         * Keeps the visitor ID in the user's preferences (`java.util.prefs`), under the node
         * `rrmobile-uploader/<name>`. [name] is the app's own, so that two apps of one user do
         * not share an ID. A packaged app needs the module `java.prefs` in its runtime.
         */
        public fun preferences(name: String): VisitorStore {
            fun node(): Preferences {
                require(name.isNotEmpty() && name.length <= Preferences.MAX_NAME_LENGTH && '/' !in name) {
                    "The name of VisitorStore.preferences must have 1 to ${Preferences.MAX_NAME_LENGTH} characters and no slash."
                }
                return Preferences.userRoot().node("rrmobile-uploader/$name")
            }
            return VisitorStore(
                read = { node().get(KEY, null) },
                write = { value ->
                    val node = node()
                    node.put(KEY, value)
                    node.flush()
                },
            )
        }

        /** Keeps the visitor ID in a small file, `rrmobile-visitor`, in [folder]. The folder is made when it is missing. */
        public fun file(folder: File): VisitorStore {
            val file = File(folder, FILE)
            return VisitorStore(
                read = { if (file.isFile && file.length() < 100) file.readText() else null },
                write = { value ->
                    folder.mkdirs()
                    file.writeText(value)
                    // For the user who runs the app, and no one else on the machine.
                    file.setReadable(false, false)
                    file.setWritable(false, false)
                    file.setReadable(true, true)
                    file.setWritable(true, true)
                },
            )
        }
    }
}
