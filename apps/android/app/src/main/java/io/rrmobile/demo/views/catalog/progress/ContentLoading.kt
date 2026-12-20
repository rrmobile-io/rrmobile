package io.rrmobile.demo.views.catalog.progress

import android.os.Handler
import android.os.Looper
import androidx.core.view.isVisible
import io.rrmobile.demo.databinding.ViewsCatPrgV02Binding

/**
 * PRG-V02: two made-up loads for a ContentLoadingProgressBar. A load asks the bar to show, and
 * asks it to hide when it is done. The bar itself decides what is seen: it waits 500 ms before
 * it shows, so the short load never shows it.
 *
 * @param result the outcome of the last load, when the row is made again
 */
internal class ContentLoading(private val row: ViewsCatPrgV02Binding, result: String?) {

    /** What the last finished load reported, or null when none has finished. */
    var result: String? = result
        private set

    private val handler = Handler(Looper.getMainLooper())

    init {
        result?.let { row.prgV02Result.text = it }
        row.prgV02Short.setOnClickListener { load(200, "200 ms") }
        row.prgV02Long.setOnClickListener { load(2000, "2 s") }
    }

    private fun load(millis: Long, length: String) {
        handler.removeCallbacksAndMessages(null)
        row.prgV02Result.text = "Loading for $length"
        row.prgV02Bar.show()
        handler.postDelayed({ finish(length) }, millis)
    }

    private fun finish(length: String) {
        val shown = row.prgV02Bar.isVisible
        row.prgV02Bar.hide()
        val outcome = if (shown) "Loaded in $length: the bar showed" else "Loaded in $length: the bar never showed"
        result = outcome
        row.prgV02Result.text = outcome
    }

    /** The row is going away: a load that is still running is dropped. */
    fun destroy() {
        handler.removeCallbacksAndMessages(null)
    }
}
