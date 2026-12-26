package io.rrmobile.kmp.internal

import io.rrmobile.kmp.InputKind
import io.rrmobile.kmp.InputSampling
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.Sampling
import io.rrmobile.kmp.TouchInteraction

/**
 * The record options that settings hold, over the app's own (specs/api/options.md, "Options from
 * data"). A new option that is data gets its line here.
 */
@RRMobileInternalApi
public object RecordSettings {
    /** What only the app sets, on any platform: code, and what says which app it is. */
    private val appOnly =
        setOf(
            "emit",
            "plugins",
            "errorHandler",
            "maskInputFn",
            "maskTextFn",
            "transformImageUrlFn",
            "emitExecutor",
            "emitQueue",
            "appVersion",
            "appBuild",
            "webScripts",
        )
    private val inputs = mapOf("all" to InputSampling.All, "last" to InputSampling.Last)

    public fun apply(
        settings: SettingsReader,
        base: RecordOptions,
    ): RecordOptions {
        val changed =
            base.copy {
                settings.int("checkoutEveryNth")?.let { checkoutEveryNth = it }
                settings.long("checkoutEveryNms")?.let { checkoutEveryNms = it }
                privacy(settings, base)
                settings.int("inlineIconSize")?.let { inlineIconSize = it }
                settings.int("maxInlineIconLength")?.let { maxInlineIconLength = it }
                settings.int("maxDrawingLength")?.let { maxDrawingLength = it }
                settings.inner("sampling")?.let { sampling = sampling(it, base.sampling) }
            }
        settings.reportOthers(appOnly)
        return changed
    }

    private fun RecordOptions.Builder.privacy(
        settings: SettingsReader,
        base: RecordOptions,
    ) {
        settings.boolean("maskAllInputs")?.let { maskAllInputs = it }
        settings.inner("maskInputOptions")?.let { kinds ->
            maskInputOptions = base.maskInputOptions + kinds.switches(InputKind.entries.associateBy { it.key })
        }
        settings.texts("maskTextKeywords")?.let { maskTextKeywords = it }
        settings.patterns("maskTextPatterns")?.let { maskTextPatterns = it }
        settings.matchers("blockSelector")?.let { blockSelector = it }
        settings.matchers("ignoreSelector")?.let { ignoreSelector = it }
        settings.matchers("maskTextSelector")?.let { maskTextSelector = it }
        settings.boolean("includePii")?.let { includePii = it }
    }

    private fun sampling(
        settings: SettingsReader,
        base: Sampling,
    ): Sampling {
        val changed =
            base.copy {
                settings
                    .read("touchMove", "false or a whole number") { wholeNumber(it) ?: it.takeIf { value -> value == false } }
                    ?.let { touchMove = it as? Long }
                settings.long("touchMoveCallback")?.let { touchMoveCallback = it }
                settings
                    .read("touchInteraction", "true, false or a map") { it as? Boolean ?: it as? Map<*, *> }
                    ?.let { value ->
                        // A map turns single interactions off, so the others are recorded.
                        touchInteraction = value != false
                        touchInteractions = if (value is Boolean) emptyMap() else base.touchInteractions + interactions(settings)
                    }
                settings.long("scroll")?.let { scroll = it }
                settings.word("input", inputs)?.let { input = it }
                settings.long("mutation")?.let { mutation = it }
            }
        settings.reportOthers()
        return changed
    }

    private fun interactions(settings: SettingsReader): Map<TouchInteraction, Boolean> =
        settings.inner("touchInteraction")?.switches(TouchInteraction.entries.associateBy { it.name }).orEmpty()
}
