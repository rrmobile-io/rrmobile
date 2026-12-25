@file:JsModule("@rrweb/browser-client")
@file:OptIn(ExperimentalWasmJsInterop::class)

package io.rrmobile.kmp.upload.internal

import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlin.js.JsModule
import kotlin.js.JsName
import kotlin.js.JsString

// rrweb's browser client, which is the uploader on the web (feature spec 015, rules 43 to 47). It
// starts rrweb itself, sends, keeps the queue and the recording ID and numbers the events.

@JsName("start")
internal external fun clientStart(options: JsAny)

@JsName("stop")
internal external fun clientStop(resetRecordingId: Boolean)

@JsName("getRecordingId")
internal external fun clientRecordingId(): JsString?

@JsName("addCustomEvent")
internal external fun clientAddCustomEvent(
    tag: String,
    payload: JsAny?,
)

@JsName("addAnnotation")
internal external fun clientAddAnnotation(annotation: JsAny)

@JsName("addMeta")
internal external fun clientAddMeta(payload: JsAny)

@JsName("addPageviewMeta")
internal external fun clientAddPageviewMeta(payload: JsAny)
