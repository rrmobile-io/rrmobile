package io.rrmobile.demo.views.catalog.text

import android.os.Bundle
import android.os.SystemClock
import android.view.LayoutInflater
import android.view.View
import android.widget.Chronometer
import androidx.core.view.isVisible
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatTxtV03Binding
import io.rrmobile.demo.databinding.ViewsCatTxtV04Binding

private const val KEY_COUNTING = "txt_v03_counting"
private const val KEY_UP = "txt_v03_up"
private const val KEY_DOWN = "txt_v03_down"
private const val KEY_SWITCHER_TEXT = "txt_v04_text"

private const val COUNT_DOWN_FROM = 5 * 60 * 1000L

/**
 * TXT-V03: clocks and chronometers. The clocks without seconds change once a minute and are
 * always on the page. Everything that changes every second is behind the row's switch: the
 * TextClock with seconds and the DigitalClock leave the page while it is off, and the
 * chronometers cannot be started.
 */
internal class Clocks(private val row: ViewsCatTxtV03Binding, state: Bundle?) : TextPart {

    private val up = Stopwatch(row.txtV03ChronometerUp, startAt = 0)
    private val down = Stopwatch(row.txtV03ChronometerDown, startAt = COUNT_DOWN_FROM)
    private var counting = state?.getBoolean(KEY_COUNTING) ?: false
    private val savedUp = state?.takeIf { it.containsKey(KEY_UP) }?.getLong(KEY_UP)
    private val savedDown = state?.takeIf { it.containsKey(KEY_DOWN) }?.getLong(KEY_DOWN)

    // The DigitalClock, while it is on the page.
    private var digitalClock: View? = null

    init {
        row.txtV03Running.setOnCheckedChangeListener { _, running -> showRunning(running) }
        row.txtV03Start.setOnClickListener { count(true) }
        row.txtV03Stop.setOnClickListener { count(false) }
        row.txtV03Reset.setOnClickListener {
            up.reset(counting)
            down.reset(counting)
        }
    }

    override fun restored() {
        up.restore(savedUp, counting)
        down.restore(savedDown, counting)
        showRunning(row.txtV03Running.isChecked)
    }

    override fun save(state: Bundle) {
        state.putBoolean(KEY_COUNTING, counting)
        state.putLong(KEY_UP, up.saved(counting))
        state.putLong(KEY_DOWN, down.saved(counting))
    }

    override fun destroy() {
        row.txtV03ChronometerUp.stop()
        row.txtV03ChronometerDown.stop()
    }

    private fun showRunning(running: Boolean) {
        row.txtV03ClockSeconds.isVisible = running
        row.txtV03ClockSecondsOff.isVisible = !running
        row.txtV03DigitalOff.isVisible = !running
        val place = row.txtV03DigitalPlace
        if (running && digitalClock == null) {
            digitalClock = LayoutInflater.from(place.context)
                .inflate(R.layout.views_cat_txt_digital_clock, place, false)
                .also(place::addView)
        } else if (!running) {
            digitalClock?.let(place::removeView)
            digitalClock = null
        }
        if (!running && counting) count(false) else showButtons()
    }

    private fun count(on: Boolean) {
        if (on == counting) return
        counting = on
        if (on) {
            up.start()
            down.start()
        } else {
            up.stop()
            down.stop()
        }
        showButtons()
    }

    private fun showButtons() {
        row.txtV03Start.isEnabled = row.txtV03Running.isChecked && !counting
        row.txtV03Stop.isEnabled = counting
        row.txtV03Result.text = if (counting) "Chronometers: running" else "Chronometers: stopped"
    }
}

/**
 * One chronometer and the time it holds while it stands still. A Chronometer has no time of
 * its own: it shows the distance between now and its base, so holding a time still means
 * moving the base.
 *
 * @param startAt the time it shows after a reset, in milliseconds
 */
private class Stopwatch(private val view: Chronometer, private val startAt: Long) {

    // Counting down, the base lies ahead of now; counting up, behind it.
    private val sign = if (view.isCountDown) 1 else -1

    // The time on the view while it stands still, in milliseconds.
    private var held = startAt

    fun start() {
        view.base = SystemClock.elapsedRealtime() + sign * held
        view.start()
    }

    fun stop() {
        view.stop()
        held = sign * (view.base - SystemClock.elapsedRealtime())
        hold()
    }

    fun reset(counting: Boolean) {
        held = startAt
        if (counting) start() else hold()
    }

    /** What to keep: the base while it counts, the held time while it stands still. */
    fun saved(counting: Boolean): Long = if (counting) view.base else held

    /** Takes back what [saved] returned before the view was made again. */
    fun restore(saved: Long?, counting: Boolean) {
        if (counting && saved != null) {
            view.base = saved
            view.start()
        } else {
            held = saved ?: startAt
            hold()
        }
    }

    /** Shows the held time without counting. */
    private fun hold() {
        view.base = SystemClock.elapsedRealtime() + sign * held
    }
}

/**
 * TXT-V04: two TextSwitchers that show the same line and swap it on the button, one with a
 * fade and one with a slide. Each makes its two text views with a factory.
 */
internal class Switchers(private val row: ViewsCatTxtV04Binding, state: Bundle?) : TextPart {

    private val texts = listOf("Free delivery over 80", "Free returns within 30 days", "New drops every Friday")
    private var shown = state?.getInt(KEY_SWITCHER_TEXT) ?: 0

    init {
        val switchers = listOf(row.txtV04Fade, row.txtV04Slide)
        val inflater = LayoutInflater.from(row.root.context)
        switchers.forEach { switcher ->
            switcher.setFactory { inflater.inflate(R.layout.views_cat_txt_switcher_text, switcher, false) }
            // No animation for the text the row starts with.
            switcher.setCurrentText(texts[shown])
        }
        row.txtV04Next.setOnClickListener {
            shown = (shown + 1) % texts.size
            switchers.forEach { it.setText(texts[shown]) }
            showResult()
        }
        showResult()
    }

    override fun save(state: Bundle) {
        state.putInt(KEY_SWITCHER_TEXT, shown)
    }

    private fun showResult() {
        row.txtV04Result.text = "Text ${shown + 1} of ${texts.size}"
    }
}
