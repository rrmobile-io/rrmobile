package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi

/**
 * Reads one map of settings, which an app loaded from somewhere (specs/api/options.md, "Options from
 * data"). A value of the wrong kind is reported and read as missing. A report names the option and
 * never says what its value was.
 */
@RRMobileInternalApi
public class SettingsReader internal constructor(
    private val settings: Map<*, *>,
    /** What stands before the name of an option in a report, such as `sampling.`. */
    private val prefix: String,
    private val report: (message: String) -> Unit,
) {
    private val asked = HashSet<String>()

    public fun boolean(name: String): Boolean? = read(name, "true or false") { it as? Boolean }

    public fun int(name: String): Int? =
        read(name, "a whole number") { value -> wholeNumber(value)?.takeIf { it in Int.MIN_VALUE..Int.MAX_VALUE }?.toInt() }

    public fun long(name: String): Long? = read(name, "a whole number") { wholeNumber(it) }

    /** One of a few words, each with what it stands for. */
    public fun <T : Any> word(
        name: String,
        words: Map<String, T>,
    ): T? = read(name, "one of ${words.keys.joinToString()}") { words[it] }

    /** The settings under [name], for a reader of their own. */
    public fun inner(name: String): SettingsReader? =
        read(name, "a map") { value -> (value as? Map<*, *>)?.let { SettingsReader(it, "$prefix$name.", report) } }

    /** Every value under a name of [keys] that is true or false. The others are reported. */
    public fun <K : Any> switches(keys: Map<String, K>): Map<K, Boolean> {
        val out = LinkedHashMap<K, Boolean>()
        for ((name, key) in keys) boolean(name)?.let { out[key] = it }
        reportOthers()
        return out
    }

    /** Every value that metadata can hold. The others are reported. */
    public fun metadata(): Map<String, Any> {
        val out = LinkedHashMap<String, Any>()
        for (name in settings.keys.filterIsInstance<String>()) {
            read(name, "a text, a number, true or false") { value ->
                value.takeIf { it is String || it is Boolean || (it is Number && it.toDouble().isFinite()) }
            }?.let { out[name] = it }
        }
        return out
    }

    /** What [take] makes of the value under [name], which is reported when that is nothing. */
    public fun <T : Any> read(
        name: String,
        expected: String,
        take: (Any) -> T?,
    ): T? {
        asked.add(name)
        val value = settings[name] ?: return null
        val taken = take(value)
        if (taken == null) tell(name, "is not $expected, and is not used")
        return taken
    }

    /** Reports every name that was not asked for: one of [appOnly], or one that is not known. */
    public fun reportOthers(appOnly: Set<String> = emptySet()) {
        for (name in settings.keys) {
            if (name in asked || settings[name] == null) continue
            val why = if (name in appOnly) "can only be set by the app" else "is not known"
            tell("$name", "$why, and is not used")
        }
    }

    /** Reports the option [name]. [problem] says what is wrong with its value, and never what the value is. */
    internal fun tell(
        name: String,
        problem: String,
    ): Unit = report("The setting $prefix$name $problem.")
}
