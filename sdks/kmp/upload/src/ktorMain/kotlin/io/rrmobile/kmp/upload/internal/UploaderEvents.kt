package io.rrmobile.kmp.upload.internal

import io.rrmobile.kmp.Event
import io.rrmobile.kmp.internal.Events
import io.rrmobile.kmp.upload.UploadOptions

internal const val EVENT_FULL_SNAPSHOT = 2
internal const val EVENT_META = 4
private const val EVENT_PLUGIN = 6

internal fun custom(
    tag: String,
    payload: Any?,
    timestamp: Long,
) = Event(Events.CUSTOM, Events.custom(tag, payload), timestamp)

internal fun isRecordingMeta(event: Event) = event.type == Events.CUSTOM && event.data["tag"] == "recording-meta"

/** `background` or `foreground` for one of the recorder's lifecycle events. */
internal fun lifecycle(event: Event): String? {
    if (event.type != EVENT_PLUGIN || event.data["plugin"] != "rrmobile/lifecycle@1") return null
    return (event.data["payload"] as? Map<*, *>)?.get("state") as? String
}

internal fun copy(value: Any?): Any? =
    when (value) {
        is Map<*, *> -> LinkedHashMap<String, Any?>().also { map -> for ((key, item) in value) map[key.toString()] = copy(item) }
        is Iterable<*> -> value.map { copy(it) }
        else -> value
    }

/** What is wrong with [options], or null. */
internal fun problem(options: UploadOptions): String? =
    when {
        options.sessionTimeout < 0 -> {
            "sessionTimeout must be 0 or more, but is ${options.sessionTimeout}"
        }

        options.maxQueueBytes <= 0 -> {
            "maxQueueBytes must be more than 0, but is ${options.maxQueueBytes}"
        }

        options.meta.values.any { it !is String && it !is Number && it !is Boolean } -> {
            "meta values must be strings, numbers or booleans"
        }

        Addresses.of(options.serverUrl, "id", options.publicApiKey) == null -> {
            "serverUrl is not an http, https, ws or wss URL: ${options.serverUrl}"
        }

        else -> {
            null
        }
    }
