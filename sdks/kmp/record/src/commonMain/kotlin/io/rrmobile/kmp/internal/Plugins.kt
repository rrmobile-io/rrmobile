package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordPlugin

/**
 * Which record plugins of an app run (specs/api/plugins.md, "Rules", rule 1): a name that starts
 * with `rrmobile/` is the recorder's own, as `rrmobile/lifecycle@1` is, and a plugin with such a
 * name is left out whole, its `observer` and its `eventProcessor`.
 */
@RRMobileInternalApi
public object Plugins {
    private const val RESERVED = "rrmobile/"

    /** The plugins that run, with no word about the ones left out. */
    public fun named(plugins: List<RecordPlugin>): List<RecordPlugin> = plugins.filter { !it.name.startsWith(RESERVED) }

    /** The plugins that run. Each one left out is reported. */
    public fun allowed(
        plugins: List<RecordPlugin>,
        report: (Throwable) -> Unit,
    ): List<RecordPlugin> =
        plugins.filter { plugin ->
            val reserved = plugin.name.startsWith(RESERVED)
            if (reserved) report(IllegalArgumentException("Plugin names that start with rrmobile/ are reserved: ${plugin.name}"))
            !reserved
        }
}
