package io.rrmobile.kmp.compose.internal

import androidx.compose.runtime.Composable
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.node.LayoutNode
import androidx.compose.ui.scene.ComposeSceneLayerView
import androidx.compose.ui.uikit.LocalUIView
import androidx.compose.ui.viewinterop.InteropViewHolder
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.Sampling
import io.rrmobile.kmp.internal.GuestOptions
import io.rrmobile.kmp.internal.GuestSession
import io.rrmobile.kmp.internal.IosAttach
import io.rrmobile.kmp.internal.IosGuest
import io.rrmobile.kmp.internal.IosSdk
import io.rrmobile.kmp.internal.NativeRead
import io.rrmobile.kmp.internal.NativeView
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.Wireframe
import kotlinx.cinterop.BetaInteropApi
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.alloc
import kotlinx.cinterop.memScoped
import kotlinx.cinterop.ptr
import kotlinx.cinterop.useContents
import kotlinx.cinterop.value
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.channels.ProducerScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.channelFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.conflate
import platform.CoreGraphics.CGFloatVar
import platform.CoreGraphics.CGPointMake
import platform.Foundation.NSClassFromString
import platform.UIKit.UIApplication
import platform.UIKit.UIColor
import platform.UIKit.UIView
import platform.UIKit.UIViewController
import platform.UIKit.UIWindow
import platform.UIKit.resolvedColorWithTraitCollection
import kotlin.math.roundToInt

// On iOS the iOS SDK records, and each Compose view is a guest of its recording (feature spec 014,
// rules 8 to 10 and 23 to 38; specs/platforms/ios.md, "A guest"). This file is that guest: it
// joins for each root composable, hands over what the reader read, and names the native views.
// Everything here runs on the main thread, which is the thread that runs Compose.

/**
 * The view or the view controller that a `UIKitView` or a `UIKitViewController` shows. Compose
 * keeps it in a declaration it marks `internal` (feature spec 013, rule 3).
 */
internal actual fun nativeViewOf(info: LayoutInfo): Any? =
    when (val shown = ((info as LayoutNode).interopViewFactoryHolder as? InteropViewHolder)?.getInteropView()) {
        is UIView -> shown
        is UIViewController -> shown.view
        else -> null
    }

/**
 * One source for every root composable: a dialog of one screen and a dialog of another are in
 * one guest's subtree, so no two readers may give the same ID.
 */
private val ids = IdSource()

internal actual fun idSource(): IdSource = ids

/** The iOS SDK records the size of the Compose view, and a new size is a change like any other. */
internal actual val SIZE_STARTS_A_SNAPSHOT: Boolean = false

@Composable
internal actual fun platformView(): Any? = LocalUIView.current

/**
 * Joins the iOS SDK's recorder as a guest while the app is attached (rules 18 to 20), and gives a
 * host for each recording that runs while it is.
 */
internal actual fun readerHosts(state: RootState): Flow<ReaderHost?> =
    channelFlow {
        IosAttach.attachment.collectLatest { attachment ->
            send(null)
            if (attachment != null) join(state, attachment.own, attachment.functions)
        }
    }.conflate()

@OptIn(ExperimentalForeignApi::class)
private suspend fun ProducerScope<ReaderHost?>.join(
    state: RootState,
    own: RecordOptions?,
    functions: io.rrmobile.kmp.AttachOptions,
) {
    var current: ComposeGuest? = null
    var joined: IosGuest? = null

    fun recording(options: Map<String, Any?>?) {
        val guest = joined ?: return
        Dialogs.forget(state)
        // A recording that Kotlin started is read with its own options. One that Swift started hands
        // its options that are data over, and Kotlin adds the ones that are code (rules 31 to 33).
        // Kotlin's own are used only while they say the same as the recording's (rule 54).
        current = options?.let { ComposeGuest(state, guest, GuestOptions.reading(it, functions, own)) }
        trySend(current)
    }
    val guest =
        IosSdk.join(
            recordingChanged = { options -> recording(options) },
            treeWanted = { IosAttach.onMain { current?.resend() } },
        ) ?: return
    joined = guest
    Dialogs.enter(state)
    try {
        // The view is named before anything is read, so the first snapshot can wait for the screen.
        guest.setView(containerOf(state.platformView as? UIView))
        recording(guest.recording)
        awaitCancellation()
    } finally {
        Dialogs.exit(state)
        guest.leave()
    }
}

/** One Compose view in one recording: what its reader reads is handed to the iOS SDK. */
@OptIn(ExperimentalForeignApi::class)
private class ComposeGuest(
    private val state: RootState,
    private val guest: IosGuest,
    override val options: RecordOptions,
) : ReaderHost {
    private val session = GuestSession(guest, IosSdk.idBase, options.sampling)
    private val container = ids.take()
    private var limitedSaid = false
    private var failures = 0
    private var left = false

    fun resend() {
        if (!left) session.resend()
    }

    override fun onReading(reading: Reading) {
        if (left) return
        failures = 0
        val view = containerOf(state.platformView as? UIView)
        guest.setView(view)
        // The subtree is one view of the size of the Compose view, with the screen inside it.
        val root = Wireframe(container, "view")
        val bounds = view?.bounds?.useContents { size.width to size.height }
        root.width = bounds?.first ?: reading.root.width
        root.height = bounds?.second ?: reading.root.height
        reading.root.children
            .firstOrNull()
            ?.let { root.children.add(it) }
        val natives = reading.natives.filter { it.window == 0 }
        // Compose shows a native view through a hole in its own drawing: what is behind a clear
        // native view on the screen is what lies behind the Compose view (rule 37).
        val behind = view?.let(::colorBehind)
        if (behind != null) for (native in natives) native.wireframe.style["backgroundColor"] = behind
        session.update(root, natives.map(::named))
        Dialogs.show(state, view, reading.root.children.drop(1), reading.scrims, reading.natives.filter { it.window > 0 }, options.sampling)
        if (reading.limited && !limitedSaid) {
            limitedSaid = true
            onReaderError(IllegalStateException("rrmobile cannot read this Compose release in full: the recording has no text."))
            // The recording says so of itself, once (feature spec 013, rule 7).
            IosSdk.recorder?.addCustomEvent("rrmobile-reader-limited", mapOf("builtWith" to reading.builtWith))
        }
    }

    override fun onReaderError(error: Throwable) {
        IosSdk.report(options.errorHandler, error)
        // A screen that cannot be read is not left in the recording as it last was: after five
        // failures in a row the guest leaves, and its view is a placeholder (feature spec 014, rule 21).
        failures++
        if (failures < FAILURES || left) return
        left = true
        Dialogs.forget(state)
        guest.leave()
    }

    private companion object {
        const val FAILURES = 5
    }
}

private fun named(native: NativeRead): NativeView = NativeView(native.wireframe.id, native.view, native.mask, native.ignore)

/**
 * The dialogs and popups of every Compose screen. Compose shows them all in one view of its own,
 * over everything else in the window, so they are one more guest: its subtree holds the windows
 * that the readers of the root composables found. The guest joins with the first window and
 * stays joined, with no view while nothing is shown, until no Compose screen is attached: a
 * guest that joins again takes a new range of IDs from the iOS SDK.
 */
@OptIn(ExperimentalForeignApi::class)
private object Dialogs {
    private class Part(
        val windows: List<Wireframe>,
        val scrims: Set<Int>,
        val natives: List<NativeRead>,
    )

    /** The Compose screens that are attached now. */
    private val roots = HashSet<RootState>()
    private val parts = LinkedHashMap<RootState, Part>()
    private var guest: IosGuest? = null
    private var session: GuestSession? = null
    private var container = 0
    private var view: UIView? = null

    /** The sampling of the recording, as the reader that last found a window has it. */
    private var sampling = Sampling()

    /** A Compose screen is attached from now on. */
    fun enter(state: RootState) {
        roots.add(state)
    }

    /** A Compose screen is not attached any more. The guest leaves with the last of them. */
    fun exit(state: RootState) {
        forget(state)
        roots.remove(state)
        if (roots.isNotEmpty()) return
        session = null
        view = null
        guest?.leave()
        guest = null
    }

    /**
     * The reader of [state], whose Compose view is [from], found these windows over the screen.
     * The ones named in [scrims] are the scrim behind a dialog, which Compose draws over the whole
     * of the view that shows the dialogs (feature spec 014, rule 56).
     */
    fun show(
        state: RootState,
        from: UIView?,
        windows: List<Wireframe>,
        scrims: Set<Int>,
        natives: List<NativeRead>,
        sampling: Sampling,
    ) {
        if (windows.isEmpty()) return forget(state)
        this.sampling = sampling
        val shown = find(from)
        if (shown != null && from != null) {
            // A window is placed from the corner of the screen's Compose view. Here it is placed in the view that shows it.
            val (moveX, moveY) = from.convertPoint(CGPointMake(0.0, 0.0), toView = shown).useContents { x to y }
            for (window in windows) {
                if (window.id in scrims) continue
                window.x += moveX
                window.y += moveY
            }
        }
        parts[state] = Part(windows, scrims, natives)
        hand(shown)
    }

    fun forget(state: RootState) {
        if (parts.remove(state) != null) hand(view)
    }

    private fun hand(shown: UIView?) {
        if (parts.isEmpty() || shown == null) {
            // Nothing to show, or nowhere to show it: the guest shows nothing and has no view.
            if (shown == null) parts.clear()
            view = null
            session?.update(null)
            guest?.setView(null)
            return
        }
        val joined =
            guest ?: IosSdk
                .join(
                    // Each recording begins with the whole subtree.
                    recordingChanged = { session = null },
                    treeWanted = { IosAttach.onMain { session?.resend() } },
                )?.also {
                    guest = it
                    container = ids.take()
                } ?: return
        view = shown
        joined.setView(shown)
        if (joined.recording == null) return
        val current = session ?: GuestSession(joined, IosSdk.idBase, sampling).also { session = it }
        val root = Wireframe(container, "view")
        shown.bounds.useContents {
            root.width = size.width
            root.height = size.height
        }
        for (part in parts.values) {
            for (window in part.windows) {
                if (window.id in part.scrims) {
                    window.x = 0.0
                    window.y = 0.0
                    window.width = root.width
                    window.height = root.height
                }
                root.children.add(window)
            }
        }
        current.update(root, parts.values.flatMap { it.natives }.map(::named))
    }

    /** The view Compose shows its dialogs and popups in, in the window of [from]. */
    private fun find(from: UIView?): UIView? {
        view?.let { known -> if (known.window != null && holdsWindows(known)) return known }
        val kind = NSClassFromString(CONTAINER) ?: return null

        fun search(inside: UIView): UIView? {
            // Compose's own views are not searched: a window is a view of the one that shows them all.
            if (inside.isKindOfClass(kind)) return inside.takeIf(::holdsWindows)
            for (sub in inside.subviews.asReversed()) (sub as? UIView)?.let(::search)?.let { return it }
            return null
        }
        val first = from?.window
        if (first != null) search(first)?.let { return it }
        for (window in UIApplication.sharedApplication.windows) {
            if (window === first) continue
            (window as? UIWindow)?.let(::search)?.let { return it }
        }
        return null
    }

    /** True for the view that holds the windows: each is a view of a class Compose marks `internal`. */
    private fun holdsWindows(view: UIView): Boolean =
        try {
            view.subviews.any { it is ComposeSceneLayerView }
        } catch (_: Throwable) {
            // A Compose release that has no such class: its dialogs are not recorded.
            false
        }
}

/** The class Compose Multiplatform's own Objective-C code gives the view that holds a Compose screen. */
private const val CONTAINER = "CMPContainerView"

/**
 * The view the iOS SDK knows as Compose's, from the view Compose names to a composable: that
 * view itself, or the nearest one of the class inside it or around it.
 */
@OptIn(ExperimentalForeignApi::class, BetaInteropApi::class)
private fun containerOf(view: UIView?): UIView? {
    if (view == null) return null
    val kind = NSClassFromString(CONTAINER) ?: return view
    if (view.isKindOfClass(kind)) return view
    var level = listOf(view)
    repeat(INSIDE) {
        level = level.flatMap { it.subviews.filterIsInstance<UIView>() }
        level.firstOrNull { it.isKindOfClass(kind) }?.let { return it }
    }
    var around = view.superview
    while (around != null) {
        if (around.isKindOfClass(kind)) return around
        around = around.superview
    }
    return view
}

private const val INSIDE = 3

/**
 * The color behind [view] on the screen: the background of the view itself or of the nearest
 * view around it that has one. Null when none has.
 */
@OptIn(ExperimentalForeignApi::class)
private fun colorBehind(view: UIView): String? {
    var current: UIView? = view
    while (current != null) {
        val color = current.backgroundColor?.resolvedColorWithTraitCollection(current.traitCollection)
        if (color != null) hex(color)?.let { return it }
        current = current.superview
    }
    return null
}

/** A color as the format writes it, or null for one that shows nothing. */
@OptIn(ExperimentalForeignApi::class)
private fun hex(color: UIColor): String? =
    memScoped {
        val red = alloc<CGFloatVar>()
        val green = alloc<CGFloatVar>()
        val blue = alloc<CGFloatVar>()
        val alpha = alloc<CGFloatVar>()
        if (!color.getRed(red.ptr, green.ptr, blue.ptr, alpha.ptr)) return null

        fun part(value: Double): String = (value.coerceIn(0.0, 1.0) * 255).roundToInt().toString(16).padStart(2, '0')
        if (alpha.value < 0.01) return null
        val rgb = "#" + part(red.value) + part(green.value) + part(blue.value)
        if (alpha.value >= 0.995) rgb else rgb + part(alpha.value)
    }
