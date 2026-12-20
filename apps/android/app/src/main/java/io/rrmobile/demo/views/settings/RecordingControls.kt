package io.rrmobile.demo.views.settings

import android.app.Application
import android.view.View
import io.rrmobile.demo.databinding.ViewsRecordingControlsBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.sdk.RecordingStatus

/**
 * SDK-01: fills `@layout/views_recording_controls` with the state of the recording and makes its
 * buttons pause, resume, stop and start it. The settings sheet and the SDK controls section both
 * show it.
 */
object RecordingControls {

    /** Shows the state now and after every press. [onChange] runs after a press changed it. */
    fun bind(binding: ViewsRecordingControlsBinding, onChange: () -> Unit = {}) {
        val application = binding.root.context.applicationContext as Application
        binding.sdk01Primary.setOnClickListener {
            if (Recording.status == RecordingStatus.Recording) Recording.pause() else Recording.start(application)
            show(binding)
            onChange()
        }
        binding.sdk01Stop.setOnClickListener {
            Recording.stop()
            show(binding)
            onChange()
        }
        show(binding)
    }

    private fun show(binding: ViewsRecordingControlsBinding) {
        val status = Recording.status
        binding.sdk01Status.text = status.label
        binding.sdk01Recording.text = when (status) {
            RecordingStatus.Recording -> "Recording ${Recording.recordingId}"
            RecordingStatus.Paused -> "Recording ${Recording.recordingId} is paused. Resume carries on with it."
            RecordingStatus.Stopped -> "Nothing is recorded. Start begins a new recording."
        }
        val error = Recording.lastError
        binding.sdk01Error.visibility = if (error == null) View.GONE else View.VISIBLE
        binding.sdk01Error.text = error?.let { "Last SDK error: $it" }
        binding.sdk01Primary.text = when (status) {
            RecordingStatus.Recording -> "Pause"
            RecordingStatus.Paused -> "Resume"
            RecordingStatus.Stopped -> "Start recording"
        }
        binding.sdk01Stop.visibility = if (status == RecordingStatus.Stopped) View.GONE else View.VISIBLE
    }
}
