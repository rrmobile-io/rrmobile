package io.rrmobile.kmp.internal

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.InputKind
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.RecordPlugin
import io.rrmobile.kmp.Sampling
import io.rrmobile.kmp.ViewInfo
import io.rrmobile.kmp.ViewKind
import io.rrmobile.kmp.WebViewOptions
import io.rrmobile.android.Annotation as NativeAnnotation
import io.rrmobile.android.Event as NativeEvent
import io.rrmobile.android.InputKind as NativeInputKind
import io.rrmobile.android.InputSampling as NativeInputSampling
import io.rrmobile.android.RecordOptions as NativeRecordOptions
import io.rrmobile.android.RecordPlugin as NativeRecordPlugin
import io.rrmobile.android.Sampling as NativeSampling
import io.rrmobile.android.TouchInteraction as NativeTouchInteraction
import io.rrmobile.android.ViewInfo as NativeViewInfo
import io.rrmobile.android.ViewKind as NativeViewKind
import io.rrmobile.android.WebViewOptions as NativeWebViewOptions

/**
 * Hands this SDK's types to the Android SDK and back (feature spec 014, rules 2 and 5). The two
 * have the same names, properties and defaults, so each value goes over as it is.
 */
@RRMobileInternalApi
public object Native {
    /** The event the Android SDK made, with the same `data`: nothing in it is copied. */
    public fun event(event: NativeEvent): Event = Event(event.type, event.data, event.timestamp)

    public fun annotation(annotation: Annotation): NativeAnnotation = when (annotation) {
        is Annotation.Caption -> NativeAnnotation.Caption(annotation.text)
        is Annotation.TimelineMarker -> NativeAnnotation.TimelineMarker(annotation.text)
    }

    public fun webView(options: WebViewOptions): NativeWebViewOptions =
        NativeWebViewOptions(options.allowedOrigins, options.scriptUrl, options.scriptIntegrity, options.keepDataUrls)

    /**
     * The options for the Android SDK. `appVersion` and `appBuild` are left out: the Android SDK
     * reads them from the app's package, and cannot be told another value yet.
     */
    public fun options(options: RecordOptions): NativeRecordOptions = NativeRecordOptions(
        plugins = options.plugins.map(::plugin),
        errorHandler = options.errorHandler,
        checkoutEveryNth = options.checkoutEveryNth,
        checkoutEveryNms = options.checkoutEveryNms,
        maskAllInputs = options.maskAllInputs,
        maskInputOptions = options.maskInputOptions.entries.associate { (kind, masked) -> inputKind(kind) to masked },
        maskInputFn = options.maskInputFn?.let { mask -> { text, view -> mask(text, view(view)) } },
        maskTextFn = options.maskTextFn?.let { mask -> { text, view -> mask(text, view(view)) } },
        maskTextKeywords = options.maskTextKeywords,
        maskTextPatterns = options.maskTextPatterns,
        blockSelector = options.blockSelector,
        ignoreSelector = options.ignoreSelector,
        maskTextSelector = options.maskTextSelector,
        transformImageUrlFn = options.transformImageUrlFn?.let { transform -> { url, view -> transform(url, view(view)) } },
        includePii = options.includePii,
        sampling = sampling(options.sampling),
        inlineIconSize = options.inlineIconSize,
    )

    private fun sampling(sampling: Sampling): NativeSampling = NativeSampling(
        touchMove = sampling.touchMove,
        touchMoveCallback = sampling.touchMoveCallback,
        touchInteraction = sampling.touchInteraction,
        touchInteractions = sampling.touchInteractions.entries.associate { (kind, on) -> NativeTouchInteraction.valueOf(kind.name) to on },
        scroll = sampling.scroll,
        input = NativeInputSampling.valueOf(sampling.input.name),
        mutation = sampling.mutation,
    )

    private fun plugin(plugin: RecordPlugin): NativeRecordPlugin = NativeRecordPlugin(
        name = plugin.name,
        options = plugin.options,
        // On Android the context of a plugin is the Application.
        observer = plugin.observer?.let { observer -> { callback, application, options -> observer(callback, application, options) } },
        eventProcessor = plugin.eventProcessor?.let { process ->
            { event ->
                val processed = process(event(event))
                NativeEvent(processed.type, processed.data, processed.timestamp)
            }
        },
    )

    private fun inputKind(kind: InputKind): NativeInputKind = NativeInputKind.valueOf(kind.name)

    private fun view(view: NativeViewInfo): ViewInfo = ViewInfo(
        kind = when (view.kind) {
            NativeViewKind.Input -> ViewKind.Input
            NativeViewKind.Text -> ViewKind.Text
            NativeViewKind.Image -> ViewKind.Image
        },
        inputKind = view.inputKind?.let { InputKind.valueOf(it.name) },
        isPassword = view.isPassword,
        identifier = view.identifier,
    )
}
