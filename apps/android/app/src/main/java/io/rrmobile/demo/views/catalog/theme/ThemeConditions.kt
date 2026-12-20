package io.rrmobile.demo.views.catalog.theme

import android.accessibilityservice.AccessibilityServiceInfo
import android.app.Activity
import android.content.pm.ActivityInfo
import android.content.res.Configuration
import android.os.Bundle
import android.os.Process
import android.os.SystemClock
import android.view.View
import android.view.accessibility.AccessibilityManager
import androidx.core.view.ViewCompat
import androidx.fragment.app.Fragment
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.window.core.layout.WindowSizeClass
import androidx.window.core.layout.computeWindowSizeClass
import androidx.window.layout.WindowMetricsCalculator
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatThmBinding
import java.util.Locale
import kotlin.math.roundToInt

private const val KEY_PROCESS = "thm_06_process"
private const val KEY_SAVED = "thm_06_saved"
private const val KEY_COUNT = "thm_07_count"
private const val KEY_READ = "thm_07_read"

/** The orientations THM-05 can hold, in the order of its chips. */
private enum class Orientation(val button: Int, val request: Int) {
    Phone(R.id.thm_05_device, ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED),
    Portrait(R.id.thm_05_portrait, ActivityInfo.SCREEN_ORIENTATION_PORTRAIT),
    Landscape(R.id.thm_05_landscape, ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE),
}

/**
 * The lifecycle events of THM-06, newest first. Kept for the process, so the activity being made
 * again does not clear it; a new process starts it again.
 */
private object LifecycleLog {
    val started: Long = SystemClock.elapsedRealtime()
    val events = ArrayList<String>()

    fun add(event: Lifecycle.Event) {
        val seconds = (SystemClock.elapsedRealtime() - started) / 1000.0
        events.add(0, String.format(Locale.US, "%.1f s  %s", seconds, event.name))
        if (events.size > 10) events.removeAt(events.lastIndex)
    }
}

/**
 * THM-05 to THM-07: conditions the system sets. The window, the lifecycle and the accessibility
 * services, and what the section sees of them. Made with the section's view and dropped with it.
 */
internal class ThemeConditions(
    private val fragment: Fragment,
    binding: ViewsCatThmBinding,
    savedInstanceState: Bundle?,
) {
    private var binding: ViewsCatThmBinding? = binding

    private val process = Process.myPid()
    private val savedProcess = savedInstanceState?.getInt(KEY_PROCESS) ?: process
    private var saved = savedInstanceState?.getInt(KEY_SAVED) ?: 0
    private var count = savedInstanceState?.getInt(KEY_COUNT) ?: 0
    private var read = savedInstanceState?.getBoolean(KEY_READ) ?: false
    private var readAction = View.NO_ID

    private val accessibility = binding.root.context.getSystemService(AccessibilityManager::class.java)
    private val stateListener = AccessibilityManager.AccessibilityStateChangeListener { showAccessibility() }
    private val touchListener = AccessibilityManager.TouchExplorationStateChangeListener { showAccessibility() }

    init {
        bindWindow(binding)
        bindLifecycle(binding)
        bindAccessibility(binding)
    }

    private fun bindWindow(binding: ViewsCatThmBinding) {
        val row = binding.thm05
        row.thm05Orientation.setOnCheckedStateChangeListener { _, ids ->
            val choice = Orientation.entries.firstOrNull { it.button == ids.firstOrNull() } ?: return@setOnCheckedStateChangeListener
            fragment.activity?.requestedOrientation = choice.request
        }
        showWindow()
    }

    /** Shows what the window is now. The activity is made again when it changes, and comes back here. */
    fun showWindow() {
        val row = binding?.thm05 ?: return
        val activity = fragment.activity ?: return
        val density = activity.resources.displayMetrics.density
        val bounds = WindowMetricsCalculator.getOrCreate().computeCurrentWindowMetrics(activity).bounds
        val width = bounds.width() / density
        val height = bounds.height() / density
        val configuration = activity.resources.configuration
        val turned = if (configuration.orientation == Configuration.ORIENTATION_LANDSCAPE) "landscape" else "portrait"
        val sizeClass = WindowSizeClass.BREAKPOINTS_V2.computeWindowSizeClass(width, height)
        val widthClass = when {
            sizeClass.isWidthAtLeastBreakpoint(WindowSizeClass.WIDTH_DP_EXTRA_LARGE_LOWER_BOUND) -> "extra large"
            sizeClass.isWidthAtLeastBreakpoint(WindowSizeClass.WIDTH_DP_LARGE_LOWER_BOUND) -> "large"
            sizeClass.isWidthAtLeastBreakpoint(WindowSizeClass.WIDTH_DP_EXPANDED_LOWER_BOUND) -> "expanded"
            sizeClass.isWidthAtLeastBreakpoint(WindowSizeClass.WIDTH_DP_MEDIUM_LOWER_BOUND) -> "medium"
            else -> "compact"
        }
        row.thm05Window.text = "Window: ${width.roundToInt()} x ${height.roundToInt()} dp, $turned"
        row.thm05Smallest.text = "Smallest width: ${configuration.smallestScreenWidthDp} dp"
        row.thm05Class.text = "Width class: $widthClass"
        row.thm05MultiWindow.text = "Split screen or a free window: " + if (activity.isInMultiWindowMode) "yes" else "no"
        val held = Orientation.entries.firstOrNull { it.request == activity.requestedOrientation } ?: Orientation.Phone
        row.thm05Orientation.check(held.button)
    }

    private fun bindLifecycle(binding: ViewsCatThmBinding) {
        val row = binding.thm06
        row.thm06Process.text = if (savedProcess == process) {
            "Process $process, the one that opened this page"
        } else {
            "Process $process: a new one. Process $savedProcess ended, and the page was restored from what it saved"
        }
        showSaved()
        row.thm06Add.setOnClickListener {
            saved += 1
            showSaved()
        }
        row.thm06Background.setOnClickListener { fragment.activity?.moveTaskToBack(true) }
        showEvents()
        fragment.viewLifecycleOwner.lifecycle.addObserver(
            LifecycleEventObserver { _, event ->
                LifecycleLog.add(event)
                showEvents()
            },
        )
    }

    private fun showSaved() {
        binding?.thm06?.thm06Saved?.text = "Saved count: $saved"
    }

    private fun showEvents() {
        binding?.thm06?.thm06Events?.text = LifecycleLog.events.joinToString("\n").ifEmpty { "None yet" }
    }

    private fun bindAccessibility(binding: ViewsCatThmBinding) {
        val row = binding.thm07
        accessibility.addAccessibilityStateChangeListener(stateListener)
        accessibility.addTouchExplorationStateChangeListener(touchListener)
        showAccessibility()
        showCount()
        row.thm07Add.setOnClickListener {
            count += 1
            showCount()
        }
        showMessage()
    }

    private fun showAccessibility() {
        val row = binding?.thm07 ?: return
        val running = accessibility.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK).size
        row.thm07TouchExploration.text =
            "Explore by touch, as TalkBack does: " + if (accessibility.isTouchExplorationEnabled) "on" else "off"
        row.thm07Services.text = "Accessibility services running: $running"
    }

    private fun showCount() {
        binding?.thm07?.thm07Count?.text = "Count: $count"
    }

    /** The message and its own action, which a screen reader offers in its actions menu. */
    private fun showMessage() {
        val message = binding?.thm07?.thm07Message ?: return
        message.text = "A message, " + if (read) "read" else "not read yet"
        if (readAction != View.NO_ID) ViewCompat.removeAccessibilityAction(message, readAction)
        readAction = ViewCompat.addAccessibilityAction(message, if (read) "Mark as not read" else "Mark as read") { _, _ ->
            read = !read
            showMessage()
            true
        }
    }

    fun save(outState: Bundle) {
        outState.putInt(KEY_PROCESS, savedProcess)
        outState.putInt(KEY_SAVED, saved)
        outState.putInt(KEY_COUNT, count)
        outState.putBoolean(KEY_READ, read)
    }

    fun destroyView() {
        accessibility.removeAccessibilityStateChangeListener(stateListener)
        accessibility.removeTouchExplorationStateChangeListener(touchListener)
        binding = null
    }

    companion object {
        /** Lets the phone decide the orientation again, when the page is left. */
        fun releaseOrientation(activity: Activity) {
            activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
        }
    }
}
