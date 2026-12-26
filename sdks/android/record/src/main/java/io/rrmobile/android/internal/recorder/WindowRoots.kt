package io.rrmobile.android.internal.recorder

import android.os.Build
import android.view.View
import android.view.inspector.WindowInspector

/**
 * Lists the root view of every window of this app: activities, dialogs,
 * popups and menus. Each dialog and popup is its own window with its own
 * Compose tree, so following activities alone would miss them.
 */
internal object WindowRoots {
    /**
     * From back to front, in the order the windows were added. Main thread only.
     *
     * Only the windows the user can see: the window of an activity that is stopped, such as one
     * that another activity covers, is still in the app's list, and Android says it is gone. An
     * activity under a dialog, a popup or a see-through activity is not stopped, and stays.
     */
    fun list(): List<View> {
        val all = if (Build.VERSION.SDK_INT >= 29) WindowInspector.getGlobalWindowViews() else legacy()
        return all.filter {
            it.isAttachedToWindow && it.visibility == View.VISIBLE && it.windowVisibility == View.VISIBLE && it.width > 0 && it.height > 0
        }
    }

    /**
     * Before Android 10 there is no public list of windows. WindowManagerGlobal
     * keeps one in a field that apps may still read on those versions.
     */
    private fun legacy(): List<View> =
        try {
            val global = Class.forName("android.view.WindowManagerGlobal")
            val instance = global.getMethod("getInstance").invoke(null)
            val field = global.getDeclaredField("mViews").apply { isAccessible = true }
            @Suppress("UNCHECKED_CAST")
            ArrayList(field.get(instance) as List<View>)
        } catch (_: Throwable) {
            emptyList()
        }
}
