package io.rrmobile.kmp.internal

import android.os.Looper
import io.rrmobile.android.guest.GuestHost
import io.rrmobile.android.guest.RRMobileGuestApi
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

    public fun annotation(annotation: Annotation): NativeAnnotation =
        when (annotation) {
            is Annotation.Caption -> NativeAnnotation.Caption(annotation.text)
            is Annotation.TimelineMarker -> NativeAnnotation.TimelineMarker(annotation.text)
        }

    public fun webView(options: WebViewOptions): NativeWebViewOptions =
        NativeWebViewOptions(options.allowedOrigins) {
            scriptUrl = options.scriptUrl
            scriptIntegrity = options.scriptIntegrity
            keepDataUrls = options.keepDataUrls
        }

    /** The meta event's `platform` of a recording that a call of this SDK started (feature spec 014, rule 40). */
    public const val PLATFORM: String = "kmp"

    /**
     * Runs [start], in which this SDK starts a recording of the Android SDK's: its meta event then
     * says `kmp` and `os: android`, and `appVersion` and `appBuild` given in Kotlin win over the
     * app's package (feature spec 014, rules 46 and 47). The Android SDK reads this on the main
     * thread, where a recording starts. On another thread [start] runs as it is, and the Android
     * SDK reports the wrong thread itself.
     */
    @OptIn(RRMobileGuestApi::class)
    public fun <T> starting(
        options: RecordOptions,
        start: () -> T,
    ): T {
        Reports.started(options.errorHandler)
        return if (Looper.myLooper() == Looper.getMainLooper()) {
            GuestHost.starting(PLATFORM, options.appVersion, options.appBuild, start)
        } else {
            start()
        }
    }

    /**
     * The options for the Android SDK. `appVersion` and `appBuild` are not among them: they are
     * said when the recording starts ([starting]).
     */
    public fun options(
        options: RecordOptions,
        errorHandler: ((Throwable) -> Unit)? = options.errorHandler,
    ): NativeRecordOptions =
        NativeRecordOptions {
            plugins = options.plugins.map(::plugin)
            this.errorHandler = errorHandler
            checkoutEveryNth = options.checkoutEveryNth
            checkoutEveryNms = options.checkoutEveryNms
            maskAllInputs = options.maskAllInputs
            maskInputOptions = options.maskInputOptions.entries.associate { (kind, masked) -> inputKind(kind) to masked }
            maskInputFn = options.maskInputFn?.let { mask -> { text, view -> mask(text, view(view)) } }
            maskTextFn = options.maskTextFn?.let { mask -> { text, view -> mask(text, view(view)) } }
            maskTextKeywords = options.maskTextKeywords
            maskTextPatterns = options.maskTextPatterns
            blockSelector = options.blockSelector
            ignoreSelector = options.ignoreSelector
            maskTextSelector = options.maskTextSelector
            transformImageUrlFn = options.transformImageUrlFn?.let { transform -> { url, view -> transform(url, view(view)) } }
            includePii = options.includePii
            sampling = sampling(options.sampling)
            inlineIconSize = options.inlineIconSize
            maxInlineIconLength = options.maxInlineIconLength
            maxDrawingLength = options.maxDrawingLength
        }

    private fun sampling(sampling: Sampling): NativeSampling =
        NativeSampling {
            touchMove = sampling.touchMove
            touchMoveCallback = sampling.touchMoveCallback
            touchInteraction = sampling.touchInteraction
            touchInteractions =
                sampling.touchInteractions.entries.associate { (kind, on) ->
                    NativeTouchInteraction.valueOf(kind.name) to on
                }
            scroll = sampling.scroll
            input = NativeInputSampling.valueOf(sampling.input.name)
            mutation = sampling.mutation
        }

    private fun plugin(plugin: RecordPlugin): NativeRecordPlugin =
        NativeRecordPlugin(
            name = plugin.name,
            options = plugin.options,
            // On Android the context of a plugin is the Application.
            observer = plugin.observer?.let { observer -> { callback, application, options -> observer(callback, application, options) } },
            eventProcessor =
                plugin.eventProcessor?.let { process ->
                    { event ->
                        val processed = process(event(event))
                        NativeEvent(processed.type, processed.data, processed.timestamp)
                    }
                },
        )

    private fun inputKind(kind: InputKind): NativeInputKind = NativeInputKind.valueOf(kind.name)

    private fun view(view: NativeViewInfo): ViewInfo =
        ViewInfo(
            kind =
                when (view.kind) {
                    NativeViewKind.Input -> ViewKind.Input
                    NativeViewKind.Text -> ViewKind.Text
                    NativeViewKind.Image -> ViewKind.Image
                },
            inputKind = view.inputKind?.let { InputKind.valueOf(it.name) },
            isPassword = view.isPassword,
            identifier = view.identifier,
        )
}
