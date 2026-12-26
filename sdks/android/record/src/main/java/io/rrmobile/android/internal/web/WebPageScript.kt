package io.rrmobile.android.internal.web

import io.rrmobile.android.internal.Json

/**
 * The script that runs at the start of every document of a listed origin in a recorded web view
 * (feature 004). It talks to the SDK through the bridge object that `addWebMessageListener` puts
 * in the page, loads rrweb's record build when the SDK says a recording started, and runs it with
 * the recording's privacy rules.
 *
 * Messages, as JSON text:
 * - page to SDK: `{"t":"hello","a":…}` when the document starts, with the origins of the pages
 *   around a frame, `{"t":"event","e":…}` for each rrweb event of the top frame, and
 *   `{"t":"error","m":…,"left":true|false}` when something fails.
 * - SDK to page: `{"t":"start","o":…}` with the options of [WebPageOptions], and `{"t":"stop"}`.
 *
 * A frame of the same origin as the page around it is recorded by that page's rrweb, so it does
 * not use the bridge: it finds the script of the page around it and follows it. A frame of another
 * listed origin runs its own rrweb, which sends its events to the page around it.
 *
 * The script is one function, in four parts that only work together, in this order:
 * [WebPageSetup], [WebPagePrivacy], [WebPageUrls] and [WebPageRecording]. The JavaScript holds no
 * dollar sign, so it fits in Kotlin raw strings as it is.
 */
internal object WebPageScript {
    /** The name of the bridge object in the page. */
    const val BRIDGE = "rrmobileBridge"

    fun source(
        scriptUrl: String,
        scriptIntegrity: String,
        keepDataUrls: Boolean,
    ): String =
        TEMPLATE
            .replace("__RRM_BRIDGE__", Json.write(BRIDGE))
            .replace("__RRM_SCRIPT_URL__", Json.write(scriptUrl))
            .replace("__RRM_SCRIPT_INTEGRITY__", Json.write(scriptIntegrity))
            .replace("__RRM_KEEP_DATA_URLS__", keepDataUrls.toString())

    private const val TEMPLATE = WebPageSetup.JS + WebPagePrivacy.JS + WebPageUrls.JS + WebPageRecording.JS
}
