package io.rrmobile.demo.views.catalog.sdk

import android.graphics.Typeface
import android.os.Bundle
import android.text.TextUtils
import android.view.View
import android.widget.TextView
import androidx.core.widget.TextViewCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import io.rrmobile.android.rrMask
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatSdkBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.sdk.RecordingStatus
import io.rrmobile.demo.views.catalog.components.SectionFragment
import io.rrmobile.demo.views.settings.RecordingControls
import java.util.Locale
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

private const val KEY_EVENT_RESULT = "sdk_04_result"
private const val KEY_EXPORT_RESULT = "sdk_06_result"

/** How often the section looks at the recorder for the live log and the recording's state. */
private const val REFRESH_MILLIS = 500L

/** Lines of the live event log (SDK-05). */
private const val LOG_LINES = 12

/**
 * Catalog section SDK of the Views catalog: the controls of the SDK under test. Rows SDK-01 to
 * SDK-07 show what the same rows of the Compose catalog show; rows SDK-V01 to SDK-V03 try the
 * markers only Views need a row for: block, ignore, and the ways a view can be marked.
 *
 * The app starts recording when it starts. This page stops and starts it, tries the markers, and
 * shows what the recorder emits. Every call to the SDK goes through [Recording]. The privacy
 * markers are view tags written in the layouts: where a chip changes a view's marker, it shows
 * another copy of the view whose layout carries that marker.
 */
class SdkSectionFragment : SectionFragment(title = "SDK controls", route = "sdk", content = R.layout.views_cat_sdk) {

    private var binding: ViewsCatSdkBinding? = null
    private var markers: SdkMarkerRows? = null

    // What the marker rows saved when the view went while the fragment stayed, as it does under
    // the stress test.
    private var kept: Bundle? = null

    // The result lines, kept for a view that is made again while the fragment stays.
    private var eventResult = "Nothing sent yet"
    private var exportResult = "Not exported yet"

    // What the recording controls show now, so they are only filled again when it changes.
    private var shownState: Triple<RecordingStatus, String?, String?>? = null

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatSdkBinding.bind(content)
        this.binding = binding
        savedInstanceState?.getString(KEY_EVENT_RESULT)?.let { eventResult = it }
        savedInstanceState?.getString(KEY_EXPORT_RESULT)?.let { exportResult = it }

        // SDK-01: the shared controls, and where recordings go.
        RecordingControls.bind(binding.sdk01.sdk01Controls) { shownState = state() }
        shownState = state()
        binding.sdk01.sdk01Server.text = Recording.serverUrl

        markers = SdkMarkerRows(binding, savedInstanceState ?: kept)
        // SDK-V03: the marker set in code, beside the two samples marked in XML.
        binding.sdkV03.sdkV03Code.rrMask()

        // SDK-04: a custom event, a timeline marker and a full snapshot.
        val events = binding.sdk04
        events.sdk04Result.text = eventResult
        events.sdk04Event.setOnClickListener { showEventResult("Custom event demo-event, count ${Recording.sendDemoEvent()}") }
        events.sdk04Marker.setOnClickListener { showEventResult("Timeline marker ${Recording.addMarker()}") }
        events.sdk04Snapshot.setOnClickListener {
            Recording.takeFullSnapshot()
            showEventResult("Full snapshot asked for")
        }

        // SDK-06: the session, as a file for the converter.
        binding.sdk06.sdk06Result.text = exportResult
        binding.sdk06.sdk06Export.setOnClickListener {
            val file = Recording.export(requireContext())
            exportResult = if (file == null) "Nothing to export" else "${file.absolutePath} (${formatBytes(file.length())})"
            this.binding?.sdk06?.sdk06Result?.text = exportResult
        }

        // SDK-07: the stress test, on a screen of its own.
        binding.sdk07.sdk07Open.setOnClickListener { navigator.open(StressTestFragment()) }

        // SDK-05 and SDK-01 follow the recorder while the page is on the screen. The log is
        // blocked, so its changes are not recorded.
        showLog()
        viewLifecycleOwner.lifecycleScope.launch {
            viewLifecycleOwner.repeatOnLifecycle(Lifecycle.State.STARTED) {
                while (true) {
                    showLog()
                    if (state() != shownState) {
                        this@SdkSectionFragment.binding?.let { RecordingControls.bind(it.sdk01.sdk01Controls) { shownState = state() } }
                        shownState = state()
                    }
                    delay(REFRESH_MILLIS)
                }
            }
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putString(KEY_EVENT_RESULT, eventResult)
        outState.putString(KEY_EXPORT_RESULT, exportResult)
        val markers = markers
        if (markers != null) markers.save(outState) else kept?.let(outState::putAll)
    }

    override fun onDestroyView() {
        kept = Bundle().also { markers?.save(it) }
        markers?.destroyView()
        markers = null
        binding = null
        super.onDestroyView()
    }

    private fun state() = Triple(Recording.status, Recording.recordingId, Recording.lastError)

    private fun showEventResult(text: String) {
        eventResult = text
        binding?.sdk04?.sdk04Result?.text = text
    }

    /** SDK-05: the counters and the newest events. */
    private fun showLog() {
        val log = binding?.sdk05 ?: return
        // Only a change is written: a text set again is a change to the screen too.
        log.sdk05Total.setTextIfChanged("${Recording.events} events, ${formatBytes(Recording.bytes)}")
        val lines = Recording.log.asReversed().take(LOG_LINES).map { line ->
            String.format(
                Locale.US,
                "%5s  %7.1f s  %s  %s",
                line.sequenceId?.toString() ?: "-",
                line.millis / 1000.0,
                line.kind,
                formatBytes(line.bytes.toLong()),
            )
        }.ifEmpty { listOf("No events yet.") }
        val holder = log.sdk05Lines
        while (holder.childCount < lines.size) {
            holder.addView(
                TextView(holder.context).apply {
                    TextViewCompat.setTextAppearance(this, R.style.Widget_Rrmobile_Sdk_Log)
                    typeface = Typeface.MONOSPACE
                    maxLines = 1
                    ellipsize = TextUtils.TruncateAt.END
                },
            )
        }
        while (holder.childCount > lines.size) holder.removeViewAt(holder.childCount - 1)
        lines.forEachIndexed { index, text -> (holder.getChildAt(index) as TextView).setTextIfChanged(text) }
    }
}

private fun TextView.setTextIfChanged(value: String) {
    if (text.toString() != value) text = value
}

/** A size in bytes, KB or MB. */
internal fun formatBytes(bytes: Long): String = when {
    bytes < 1024 -> "$bytes B"
    bytes < 1024 * 1024 -> String.format(Locale.US, "%.1f KB", bytes / 1024.0)
    else -> String.format(Locale.US, "%.2f MB", bytes / (1024.0 * 1024.0))
}
