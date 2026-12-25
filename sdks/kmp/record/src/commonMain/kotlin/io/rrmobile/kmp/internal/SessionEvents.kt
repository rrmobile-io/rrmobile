@file:OptIn(RRMobileInternalApi::class)

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions

private const val FORMAT_VERSION = 1
private const val LIFECYCLE_PLUGIN = "rrmobile/lifecycle@1"

/** What the meta event of a screen called [name] says (specs/platforms/kmp.md, "Meta event"). */
internal fun metaData(
    reading: Reading,
    name: String,
    options: RecordOptions,
    platform: PlatformInfo,
): Map<String, Any?> {
    val rrmobile = LinkedHashMap<String, Any?>()
    rrmobile["version"] = FORMAT_VERSION
    rrmobile["platform"] = "kmp"
    rrmobile["toolkit"] = "compose"
    rrmobile["sdk"] = RecordingSession.SDK_VERSION
    rrmobile["appVersion"] = options.appVersion ?: platform.appVersion
    rrmobile["appBuild"] = options.appBuild ?: platform.appBuild
    rrmobile["osVersion"] = platform.osVersion
    rrmobile["density"] = reading.density
    rrmobile["layoutDirection"] = if (reading.rightToLeft) "rtl" else "ltr"
    rrmobile["os"] = platform.os
    platform.locale?.let { rrmobile["locale"] = it }
    return linkedMapOf(
        "href" to name,
        "width" to Wireframe.point(reading.root.width),
        "height" to Wireframe.point(reading.root.height),
        "rrmobile" to rrmobile,
    )
}

/** The app went to the background or returned (specs/api/recorder.md, "App lifecycle"). */
internal fun lifecycleData(background: Boolean): Map<String, Any?> =
    pluginData(LIFECYCLE_PLUGIN, linkedMapOf("state" to if (background) "background" else "foreground"))

internal fun pluginData(
    name: String,
    payload: Any?,
): Map<String, Any?> = linkedMapOf("plugin" to name, "payload" to payload)

internal fun resizeData(reading: Reading): Map<String, Any?> =
    linkedMapOf(
        "source" to SOURCE_VIEWPORT_RESIZE,
        "width" to Wireframe.point(reading.root.width),
        "height" to Wireframe.point(reading.root.height),
    )

internal fun mutationData(changes: Changes): Map<String, Any?> =
    linkedMapOf(
        "source" to SOURCE_MUTATION,
        "removes" to changes.removes,
        "adds" to changes.adds,
        "texts" to changes.texts,
        "attributes" to changes.attributes,
    )

internal fun limitedData(reading: Reading): Map<String, Any?> =
    linkedMapOf("tag" to "rrmobile-reader-limited", "payload" to linkedMapOf("builtWith" to reading.builtWith))

/** The IDs of a wireframe and of everything in it. */
internal fun idsOf(root: Wireframe): Set<Int> {
    val ids = HashSet<Int>()

    fun collect(node: Wireframe) {
        ids.add(node.id)
        for (child in node.children) collect(child)
    }
    collect(root)
    return ids
}
