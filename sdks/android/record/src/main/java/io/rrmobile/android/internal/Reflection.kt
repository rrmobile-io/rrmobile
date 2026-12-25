package io.rrmobile.android.internal

import java.lang.reflect.Field

/**
 * Reads private fields of Compose's modifier objects by name, and remembers
 * where each one is. A field that is missing, because a Compose release
 * renamed it or R8 did, reads as null and that part of the style is left out.
 * Main thread only.
 */
@RRMobileInternalApi
public class Reflection {
    private val fields = HashMap<Class<*>, HashMap<String, Field?>>()

    public fun get(
        target: Any,
        name: String,
    ): Any? {
        val known = fields.getOrPut(target.javaClass) { HashMap() }
        val field = if (known.containsKey(name)) known[name] else find(target.javaClass, name).also { known[name] = it }
        return try {
            field?.get(target)
        } catch (_: Throwable) {
            null
        }
    }

    private fun find(
        type: Class<*>,
        name: String,
    ): Field? {
        var current: Class<*>? = type
        while (current != null) {
            try {
                return current.getDeclaredField(name).apply { isAccessible = true }
            } catch (_: Throwable) {
                current = current.superclass
            }
        }
        return null
    }
}
