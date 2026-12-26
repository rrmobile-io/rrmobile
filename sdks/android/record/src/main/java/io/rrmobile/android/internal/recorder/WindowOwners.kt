package io.rrmobile.android.internal.recorder

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import android.view.View
import android.view.Window

/** The activity a window's content was created in. A dialog shown by an activity has one too. */
internal fun activityOf(window: View): Activity? {
    var context: Context? = window.findViewById<View>(android.R.id.content)?.context ?: window.context
    while (context is ContextWrapper) {
        if (context is Activity) return context
        context = context.baseContext
    }
    return null
}

/**
 * The window a root view belongs to. An activity gives its own. A dialog's is in a private
 * field of its root view; a popup has none, so touches on a popup are not recorded.
 */
internal fun windowOf(view: View): Window? {
    activityOf(view)?.window?.let { if (it.decorView === view) return it }
    var type: Class<*>? = view.javaClass
    while (type != null && type != View::class.java) {
        try {
            val field = type.getDeclaredField("mWindow")
            field.isAccessible = true
            return field.get(view) as? Window
        } catch (_: Throwable) {
            type = type.superclass
        }
    }
    return null
}
