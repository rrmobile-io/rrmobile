@file:JsModule("@rrmobile/converter")
@file:OptIn(ExperimentalWasmJsInterop::class)

package io.rrmobile.kmp.internal

import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlin.js.JsModule

// The converter's part for a Compose canvas in a page that rrweb records
// (specs/format/rrweb-mapping.md, "A guest in another page"). It is JavaScript, in the
// converter's npm package: this SDK holds no way of its own to make rrweb events.

/** The record plugin for rrweb, or for rrweb's browser client. */
internal external fun composePlugin(options: JsAny): JsAny

/** The guest's side: it takes wireframe-format events and hands rrweb events to the plugin. */
internal external interface ComposeGuest : JsAny {
    fun push(event: JsAny?)
    fun leave()
}

internal external fun composeGuest(options: JsAny): ComposeGuest
