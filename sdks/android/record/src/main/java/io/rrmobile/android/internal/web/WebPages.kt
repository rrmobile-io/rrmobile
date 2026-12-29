package io.rrmobile.android.internal.web

import io.rrmobile.android.InputSampling
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.ViewInfo
import io.rrmobile.android.ViewKind
import io.rrmobile.android.internal.Json

/**
 * The message that starts rrweb in a recorded page, with the recording's options
 * (specs/api/web-views.md#rrweb-options-in-the-page). The page compiles it in [WebPageScript].
 */
internal object WebPageOptions {
    fun start(options: RecordOptions): String =
        Json.write(
            linkedMapOf(
                "t" to "start",
                "o" to
                    linkedMapOf(
                        "checkoutEveryNth" to options.checkoutEveryNth,
                        "checkoutEveryNms" to options.checkoutEveryNms,
                        "maskAllInputs" to options.maskAllInputs,
                        "maskInputKinds" to
                            options.maskInputOptions
                                .filterValues { it }
                                .keys
                                .map { it.key },
                        "maskTextKeywords" to options.maskTextKeywords.map { it.lowercase() },
                        "maskTextPatterns" to options.maskTextPatterns.map(::regex),
                        "blockSelector" to selector(options.blockSelector),
                        "ignoreSelector" to selector(options.ignoreSelector),
                        "maskTextSelector" to selector(options.maskTextSelector),
                        "sampling" to
                            linkedMapOf(
                                "scroll" to options.sampling.scroll,
                                "input" to if (options.sampling.input == InputSampling.Last) "last" else "all",
                            ),
                    ),
            ),
        )

    const val STOP = """{"t":"stop"}"""

    /** A selector's strings stay strings; a regular expression becomes its source and flags. Anything else was reported by [PrivacyRules]. */
    private fun selector(list: List<Any>): List<Any> =
        list.mapNotNull {
            when (it) {
                is String -> it
                is Regex -> regex(it)
                else -> null
            }
        }

    /**
     * A regular expression as JavaScript takes it. Its options become flags, and so do flags at
     * its very start, such as `(?i)`, which JavaScript does not read. Anything else that only
     * Java reads makes the page report it and mask everything (specs/api/web-views.md#privacy-in-a-page, rule 5).
     */
    fun regex(regex: Regex): Map<String, String> {
        var source = regex.pattern
        val flags = StringBuilder()
        val inline = LEADING_FLAGS.find(source)
        if (inline != null) {
            for (flag in inline.groupValues[1]) if (flags.indexOf(flag.toString()) < 0) flags.append(flag)
            source = source.substring(inline.range.last + 1)
        }

        fun add(
            option: RegexOption,
            flag: Char,
        ) {
            if (option in regex.options && flags.indexOf(flag.toString()) < 0) flags.append(flag)
        }
        add(RegexOption.IGNORE_CASE, 'i')
        add(RegexOption.MULTILINE, 'm')
        add(RegexOption.DOT_MATCHES_ALL, 's')
        return linkedMapOf("source" to source, "flags" to flags.toString())
    }

    private val LEADING_FLAGS = Regex("""^\(\?([ims]+)\)""")
}

/**
 * Turns the messages of recorded pages into the payloads of web page events
 * (specs/format/events.md#web-pages). Runs on the recorder's background thread, which is where
 * the app's `transformImageUrlFn` is called. To know which element an image address in a later
 * change belongs to, it keeps the tag and identifier of each element of each page.
 */
internal class WebPages(
    private val transform: ((String, ViewInfo) -> String?)?,
    private val report: (Throwable) -> Unit,
) {
    private class Element(
        val tag: String,
        var testId: String?,
        var idAttribute: String?,
    ) {
        val identifier: String? get() = testId?.takeIf { it.isNotEmpty() } ?: idAttribute?.takeIf { it.isNotEmpty() }
    }

    /** The elements of each page, by the `id` of its web view's wireframe and then by rrweb's node id. */
    private val pages = HashMap<Long, HashMap<Long, Element>>()

    /** The payload of one event of the page of the wireframe [id], or null for a message that holds none. */
    fun event(
        id: Number,
        message: String,
    ): Map<String, Any?>? {
        val parsed = Json.read(message) as? Map<*, *> ?: return null

        @Suppress("UNCHECKED_CAST")
        val event = parsed["e"] as? MutableMap<String, Any?> ?: return null
        if (transform != null) images(id, event)
        return linkedMapOf("id" to id, "event" to event)
    }

    fun left(id: Number): Map<String, Any?> {
        pages.remove(id.toLong())
        return linkedMapOf("id" to id, "left" to true)
    }

    private fun images(
        id: Number,
        event: Map<String, Any?>,
    ) {
        val data = event["data"] as? Map<*, *> ?: return
        when ((event["type"] as? Number)?.toInt()) {
            FULL_SNAPSHOT -> {
                val elements = HashMap<Long, Element>()
                pages[id.toLong()] = elements
                node(data["node"], elements)
            }

            INCREMENTAL_SNAPSHOT -> {
                if ((data["source"] as? Number)?.toInt() != SOURCE_MUTATION) return
                val elements = pages.getOrPut(id.toLong()) { HashMap() }
                (data["removes"] as? List<*>)?.forEach { remove ->
                    ((remove as? Map<*, *>)?.get("id") as? Number)?.let { elements.remove(it.toLong()) }
                }
                (data["adds"] as? List<*>)?.forEach { add -> node((add as? Map<*, *>)?.get("node"), elements) }
                (data["attributes"] as? List<*>)?.forEach { change -> attributes(change, elements) }
            }
        }
    }

    private fun attributes(
        change: Any?,
        elements: Map<Long, Element>,
    ) {
        val map = change as? Map<*, *> ?: return
        val element = (map["id"] as? Number)?.let { elements[it.toLong()] } ?: return

        @Suppress("UNCHECKED_CAST")
        val attributes = map["attributes"] as? MutableMap<String, Any?> ?: return
        if (attributes.containsKey("data-testid")) element.testId = attributes["data-testid"] as? String
        if (attributes.containsKey("id")) element.idAttribute = attributes["id"] as? String
        addresses(element, attributes)
    }

    /** One serialized node and everything inside it. */
    private fun node(
        value: Any?,
        elements: HashMap<Long, Element>,
    ) {
        val node = value as? Map<*, *> ?: return
        if ((node["type"] as? Number)?.toInt() == NODE_ELEMENT) {
            @Suppress("UNCHECKED_CAST")
            val attributes = node["attributes"] as? MutableMap<String, Any?>
            val element =
                Element(
                    (node["tagName"] as? String).orEmpty().lowercase(),
                    attributes?.get("data-testid") as? String,
                    attributes?.get("id") as? String,
                )
            (node["id"] as? Number)?.let { elements[it.toLong()] = element }
            if (attributes != null) addresses(element, attributes)
        }
        (node["childNodes"] as? List<*>)?.forEach { node(it, elements) }
    }

    /** Calls the app's function for each image address of the element (feature spec 004, rule 19). */
    private fun addresses(
        element: Element,
        attributes: MutableMap<String, Any?>,
    ) {
        val names = IMAGE_ATTRIBUTES[element.tag] ?: return
        for (name in names) {
            val value = attributes[name] as? String ?: continue
            if (value.isBlank()) continue
            attributes[name] = if (name == "srcset") srcset(value, element) else one(value.trim(), element).orEmpty()
        }
    }

    private fun srcset(
        value: String,
        element: Element,
    ): String =
        value
            .split(',')
            .mapNotNull { candidate ->
                val trimmed = candidate.trim()
                if (trimmed.isEmpty()) return@mapNotNull null
                val space = trimmed.indexOfFirst { it.isWhitespace() }
                val url = if (space < 0) trimmed else trimmed.substring(0, space)
                val descriptor = if (space < 0) "" else trimmed.substring(space)
                one(url, element)?.let { it + descriptor }
            }.joinToString(", ")

    /** The address the app's function gives, or null when it gives none or fails. */
    private fun one(
        url: String,
        element: Element,
    ): String? =
        try {
            transform?.invoke(url, ViewInfo(ViewKind.Image, null, false, element.identifier))
        } catch (error: Throwable) {
            report(error)
            null
        }

    private companion object {
        // rrweb's numbers: event types, the mutation source and the element node type.
        const val FULL_SNAPSHOT = 2
        const val INCREMENTAL_SNAPSHOT = 3
        const val SOURCE_MUTATION = 0
        const val NODE_ELEMENT = 2

        /** The attributes that hold an image address, by tag (feature spec 004, rule 19). `image` is SVG's. */
        val IMAGE_ATTRIBUTES =
            mapOf(
                "img" to listOf("src", "srcset"),
                "source" to listOf("src", "srcset"),
                "video" to listOf("poster"),
                "image" to listOf("href", "xlink:href"),
            )
    }
}
