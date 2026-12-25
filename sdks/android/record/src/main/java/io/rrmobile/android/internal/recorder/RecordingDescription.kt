package io.rrmobile.android.internal.recorder

import android.app.Application
import android.os.Build
import android.view.View
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.internal.Guests

/** Says where a recording is made: the `rrmobile` object of its meta events. */
internal class RecordingDescription(
    private val application: Application,
    private val options: RecordOptions,
) {
    /** What the guest's code that started this recording says about it, or null (feature spec 012, rule 48). */
    private val startedBy = Guests.next.also { Guests.next = null }

    /** The `rrmobile` object of a meta event: where the recording was made, and which toolkits the reading recorded. */
    fun of(toolkit: String): Map<String, Any?> {
        val configuration = application.resources.configuration
        val map =
            linkedMapOf<String, Any?>(
                "version" to Recorder.FORMAT_VERSION,
                "platform" to (startedBy?.platform ?: "android"),
                "toolkit" to toolkit,
                "sdk" to Recorder.SDK_VERSION,
            )
        try {
            val info = application.packageManager.getPackageInfo(application.packageName, 0)
            map["appVersion"] = info.versionName.orEmpty()
            @Suppress("DEPRECATION")
            map["appBuild"] = (if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()).toString()
        } catch (_: Exception) {
            map["appVersion"] = ""
            map["appBuild"] = ""
        }
        if (startedBy != null) {
            // What the guest's code gave wins over what the platform says (rule 50).
            startedBy.appVersion?.let { map["appVersion"] = it }
            startedBy.appBuild?.let { map["appBuild"] = it }
            map["os"] = "android"
        }
        map["osVersion"] = Build.VERSION.RELEASE.orEmpty()
        map["apiLevel"] = Build.VERSION.SDK_INT
        map["density"] = application.resources.displayMetrics.density
        map["layoutDirection"] = if (configuration.layoutDirection == View.LAYOUT_DIRECTION_RTL) "rtl" else "ltr"
        DeviceFonts.get().takeIf { it.isNotEmpty() }?.let { map["fonts"] = it }
        if (options.includePii) map["deviceModel"] = Build.MODEL.orEmpty()
        map["locale"] = configuration.locales[0].toLanguageTag()
        return map
    }
}
