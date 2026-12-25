package io.rrmobile.android

import android.app.Activity
import android.app.Dialog
import android.content.Intent
import android.os.Bundle
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.compose.foundation.text.BasicText
import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Which windows a reading holds: those the user can see. The window of an activity that another
 * one covers is not recorded, and the window under a dialog or a see-through activity is.
 */
@RunWith(AndroidJUnit4::class)
class WindowsTest : RecorderTest() {
    /** The texts of a full snapshot taken now. The test's own activity may not be in front. */
    private fun textsNow(name: String): List<Any?> {
        var count = -1
        while (count != events.size) {
            count = events.size
            Thread.sleep(400)
        }
        val before = events.size
        RRMobile.takeFullSnapshot()
        waitFor("a full snapshot") { events.size > before && events.last().type == 2 }
        log(name, events.last())
        return latestTexts()
    }

    /** The texts the test shows, without the title bar an activity may have. */
    private fun latestTexts(): List<Any?> = latestSnapshot().filter { it["type"] == "text" }.map { it["text"] }.filter { it in shown }

    private val shown = setOf("First", "Other", "Dialog", "Above")

    @Test
    fun anActivityThatIsCoveredIsNotRecorded() {
        show { BasicText("First") }
        record()
        assertEquals(listOf<Any?>("First"), latestTexts())

        // Another activity covers the first, which is stopped: its window is no longer read.
        rule.runOnUiThread { rule.activity.startActivity(Intent(rule.activity, OtherActivity::class.java)) }
        waitFor("the other activity") { OtherActivity.current != null && events.any { it.type == 4 && it.data["href"] == "OtherActivity" } }
        // Android stops the first a moment after the other is in front; until then both are on screen.
        waitFor("the first activity to be stopped") { textsNow("windows-covered") == listOf<Any?>("Other") }
        assertEquals(listOf<Any?>("Other"), textsNow("windows-covered"))

        // Coming back, the first is recorded again, and the other is gone.
        rule.runOnUiThread { OtherActivity.current?.finish() }
        waitFor("the other activity to be gone") { OtherActivity.current == null }
        assertEquals(listOf<Any?>("First"), textsNow("windows-back"))
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun anActivityUnderADialogOrASeeThroughActivityIsRecorded() {
        show { BasicText("First") }
        record()

        // The activity under a dialog is not stopped.
        var dialog: Dialog? = null
        rule.runOnUiThread {
            dialog =
                Dialog(rule.activity).also {
                    it.setContentView(TextView(rule.activity).apply { text = "Dialog" })
                    it.show()
                }
        }
        waitFor("the dialog") { latestTexts().contains("Dialog") || textsNow("windows-dialog").contains("Dialog") }
        assertEquals(listOf<Any?>("First", "Dialog"), textsNow("windows-dialog"))
        rule.runOnUiThread { dialog?.dismiss() }

        // Nor is the one under an activity it shows through.
        rule.runOnUiThread { rule.activity.startActivity(Intent(rule.activity, SeeThroughActivity::class.java)) }
        waitFor("the see-through activity") { SeeThroughActivity.current != null }
        try {
            waitFor("its text") { textsNow("windows-see-through").contains("Above") }
            assertEquals(listOf<Any?>("First", "Above"), textsNow("windows-see-through"))
        } finally {
            rule.runOnUiThread { SeeThroughActivity.current?.finish() }
            waitFor("the see-through activity to be gone") { SeeThroughActivity.current == null }
        }
        assertEquals(emptyList<Throwable>(), errors.toList())
    }
}

/** An activity with a see-through window: the activity below it stays on the screen. */
class SeeThroughActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        current = this
        setContentView(TextView(this).apply { text = "Above" })
    }

    override fun onDestroy() {
        if (current === this) current = null
        super.onDestroy()
    }

    companion object {
        @Volatile
        var current: SeeThroughActivity? = null
    }
}
