@file:OptIn(ExperimentalWasmJsInterop::class)

package io.rrmobile.kmp.internal

import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny

// The JavaScript this target needs, one small function each. rrweb's options, its events and the
// plugin are JavaScript objects: they are made and read here, and never copied into Kotlin.

internal fun jsObject(): JsAny = js("({})")

internal fun jsArray(): JsAny = js("([])")

internal fun jsPush(
    array: JsAny,
    value: JsAny?,
): Unit = js("{ array.push(value); }")

internal fun jsSet(
    target: JsAny,
    key: String,
    value: JsAny?,
): Unit = js("{ target[key] = value; }")

internal fun jsSetString(
    target: JsAny,
    key: String,
    value: String,
): Unit = js("{ target[key] = value; }")

internal fun jsSetBoolean(
    target: JsAny,
    key: String,
    value: Boolean,
): Unit = js("{ target[key] = value; }")

internal fun jsSetNumber(
    target: JsAny,
    key: String,
    value: Double,
): Unit = js("{ target[key] = value; }")

internal fun jsGet(
    target: JsAny,
    key: String,
): JsAny? = js("target[key]")

internal fun jsNumber(
    target: JsAny,
    key: String,
): Double = js("Number(target[key])")

internal fun jsParse(text: String): JsAny? = js("JSON.parse(text)")

internal fun jsStringify(value: JsAny?): String = js("JSON.stringify(value) ?? 'null'")

/** What an error of JavaScript's says. */
internal fun jsMessage(error: JsAny?): String = js("String(error && error.message ? error.message : error)")

internal fun jsIsFunction(value: JsAny?): Boolean = js("typeof value === 'function'")

internal fun jsIsObject(value: JsAny?): Boolean = js("typeof value === 'object' && value !== null && !Array.isArray(value)")

/** A plugin's `eventProcessor` of rrweb's: it takes an event and answers one. */
internal fun jsSetProcessor(
    target: JsAny,
    key: String,
    process: (JsAny) -> JsAny,
): Unit = js("{ target[key] = (event) => process(event); }")

internal fun jsCall(callee: JsAny): Unit = js("{ callee(); }")

internal fun jsSetAction(
    target: JsAny,
    key: String,
    action: () -> Unit,
): Unit = js("{ target[key] = () => { action(); }; }")

internal fun jsSetListener(
    target: JsAny,
    key: String,
    listener: (JsAny?) -> Unit,
): Unit = js("{ target[key] = (value) => { listener(value); }; }")

internal fun jsSetFlagListener(
    target: JsAny,
    key: String,
    listener: (Boolean) -> Unit,
): Unit = js("{ target[key] = (value) => { listener(value === true); }; }")

/** rrweb's `emit`: an event, and whether it belongs to a checkout. */
internal fun jsSetEmit(
    target: JsAny,
    key: String,
    emit: (JsAny, Boolean) -> Unit,
): Unit = js("{ target[key] = (event, isCheckout) => { emit(event, isCheckout === true); }; }")

/** A function of JavaScript's that answers [value], such as the guest's `canvas`. */
internal fun jsSetAnswer(
    target: JsAny,
    key: String,
    value: JsAny,
): Unit = js("{ target[key] = () => value; }")

/** Whether two values are one object of JavaScript's. */
internal fun jsSame(
    first: JsAny?,
    second: JsAny?,
): Boolean = js("first === second")

/** Calls [action] once after [ms] milliseconds. The answer cancels it with [jsCancel]. */
internal fun jsAfter(
    ms: Int,
    action: () -> Unit,
): JsAny? = js("setTimeout(() => { action(); }, ms)")

internal fun jsCancel(timer: JsAny?): Unit = js("{ clearTimeout(timer); }")

/** Milliseconds since 1970, by the page's clock. */
internal fun jsNow(): Double = js("Date.now()")

internal fun jsWarn(message: String): Unit = js("{ console.warn(message); }")

/** Whether the page is in a tab nobody sees: the browser draws no frame there, and Compose shows nothing. */
internal fun jsPageHidden(): Boolean = js("typeof document !== 'undefined' && document.visibilityState === 'hidden'")

/** Calls [action] once, the next time the page is seen. */
internal fun jsWhenSeen(action: () -> Unit): Unit =
    js(
        "{ const seen = () => { if (document.visibilityState === 'hidden') return; document.removeEventListener('visibilitychange', seen); action(); }; document.addEventListener('visibilitychange', seen); }",
    )
