@file:JsModule("@rrweb/record")
@file:OptIn(ExperimentalWasmJsInterop::class)

package io.rrmobile.kmp.internal

import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlin.js.JsModule

/** rrweb's `record`: a function, with the calls of a running recording on it. */
internal external interface RrwebRecord : JsAny {
    fun takeFullSnapshot(isCheckout: Boolean)
}

/** rrweb's recorder, from its record-only package: the replayer is not brought into the app. */
internal external val record: RrwebRecord
