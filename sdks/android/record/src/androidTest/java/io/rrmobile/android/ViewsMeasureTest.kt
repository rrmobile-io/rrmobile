package io.rrmobile.android

import android.content.Context
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.CheckBox
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.Masker
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.TreeWalker
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.events.Differ
import io.rrmobile.android.internal.recorder.WindowRoots
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith

/**
 * What recording costs on a busy screen of Android Views, beside [MeasureTest] for Compose: a
 * few hundred views with texts, pictures, backgrounds, controls and a list. It asserts little;
 * it writes its numbers to logcat under the tag `rrmobile-measure`. The test build is not
 * optimised, so the times are an upper bound for a release build.
 *
 * Its loops take minutes, so it runs only when it is asked for, with
 * `-Pandroid.testInstrumentationRunnerArguments.measure=true`. Otherwise it is skipped.
 */
@RunWith(AndroidJUnit4::class)
class ViewsMeasureTest : ViewsRecorderTest() {
    @Before
    fun onlyWhenAskedFor() {
        assumeTrue("No measure argument", InstrumentationRegistry.getArguments().getString("measure") == "true")
    }

    private fun say(line: String) = Log.i("rrmobile-measure", "views: $line")

    private fun median(values: List<Double>) = values.sorted()[values.size / 2]

    private fun high(values: List<Double>) = values.sorted()[values.size * 95 / 100]

    private fun count(wireframe: Wireframe): Int = 1 + (wireframe.children?.sumOf { count(it) } ?: 0)

    private fun views(view: View): Int = 1 + if (view is ViewGroup) (0 until view.childCount).sumOf { views(view.getChildAt(it)) } else 0

    private fun rounded(
        color: Int,
        radius: Float,
    ): GradientDrawable {
        val shape = GradientDrawable()
        shape.setColor(color)
        shape.cornerRadius = px(radius).toFloat()
        return shape
    }

    /** One card of the list: a picture, two lines of text and a check box, on a rounded background. */
    private fun card(context: Context): LinearLayout {
        val row = LinearLayout(context)
        row.background = rounded(0xFFEFEFEF.toInt(), 12f)
        row.setPadding(px(8f), px(4f), px(8f), px(4f))
        row.gravity = Gravity.CENTER_VERTICAL
        row.layoutParams =
            RecyclerView.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, px(48f)).also { it.setMargins(px(8f), px(2f), px(8f), px(2f)) }
        val picture = ImageView(context)
        picture.setImageDrawable(rounded(Color.GRAY, 8f))
        row.addView(picture, LinearLayout.LayoutParams(px(36f), px(36f)))
        val lines = LinearLayout(context)
        lines.orientation = LinearLayout.VERTICAL
        lines.addView(TextView(context).also { it.textSize = 12f })
        lines.addView(TextView(context).also { it.textSize = 10f })
        row.addView(lines, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).also { it.marginStart = px(8f) })
        row.addView(CheckBox(context))
        return row
    }

    private class Cards(
        private val make: (Context) -> LinearLayout,
    ) : RecyclerView.Adapter<RecyclerView.ViewHolder>() {
        override fun getItemCount() = 2000

        override fun onCreateViewHolder(
            parent: ViewGroup,
            viewType: Int,
        ): RecyclerView.ViewHolder = object : RecyclerView.ViewHolder(make(parent.context)) {}

        override fun onBindViewHolder(
            holder: RecyclerView.ViewHolder,
            position: Int,
        ) {
            val row = holder.itemView as LinearLayout
            val lines = row.getChildAt(1) as LinearLayout
            (lines.getChildAt(0) as TextView).text = "Card number $position"
            (lines.getChildAt(1) as TextView).text = "A second line that says more about card $position"
            (row.getChildAt(2) as CheckBox).isChecked = position % 2 == 0
        }
    }

    @Test
    fun aScreenOfViews() {
        var list: RecyclerView? = null
        val screen =
            showView { context ->
                val column = LinearLayout(context)
                column.orientation = LinearLayout.VERTICAL
                column.setBackgroundColor(Color.WHITE)
                // A header: a title, a picture and an indicator, on a color.
                val header = LinearLayout(context)
                header.setBackgroundColor(0xFF6750A4.toInt())
                header.setPadding(px(12f), px(8f), px(12f), px(8f))
                header
                    .addView(
                        TextView(context).also { it.text = "A busy screen of views" },
                        LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f),
                    )
                header
                    .addView(
                        ImageView(context).also { it.setImageDrawable(ColorDrawable(Color.YELLOW)) },
                        LinearLayout.LayoutParams(px(24f), px(24f)),
                    )
                header
                    .addView(
                        ProgressBar(context, null, android.R.attr.progressBarStyleHorizontal).also { it.progress = 40 },
                        LinearLayout.LayoutParams(px(60f), px(24f)),
                    )
                column.addView(header)
                // A grid of small tiles: a box with a rounded background, a border and a number.
                repeat(8) { line ->
                    val row = LinearLayout(context)
                    repeat(10) { cell ->
                        val tile = FrameLayout(context)
                        tile.background =
                            rounded(
                                if ((line + cell) % 2 ==
                                    0
                                ) {
                                    0xFFE8DEF8.toInt()
                                } else {
                                    0xFFFFD8E4.toInt()
                                },
                                6f,
                            ).also { it.setStroke(px(1f), Color.DKGRAY) }
                        tile.addView(
                            TextView(context).also {
                                it.text = "${line * 10 + cell}"
                                it.textSize = 10f
                            },
                            FrameLayout
                                .LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.CENTER),
                        )
                        row.addView(tile, LinearLayout.LayoutParams(0, px(24f), 1f).also { it.setMargins(px(1f), px(1f), px(1f), px(1f)) })
                    }
                    column.addView(row)
                }
                // A list that makes its cards as they come.
                val cards = RecyclerView(context)
                cards.layoutManager = LinearLayoutManager(context)
                cards.adapter = Cards(::card)
                cards.itemAnimator = null
                list = cards
                column.addView(cards, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
                column
            }
        val cards = list!!
        val options = RecordOptions()
        val walker = TreeWalker(IdRegistry(), density, PrivacyRules(options) { throw it })
        val masker = Masker(options) { throw it }

        // The main thread's part: reading the whole UI once.
        val walks = ArrayList<Double>()
        var tree: Wireframe? = null
        repeat(250) { round ->
            rule.runOnUiThread {
                val windows = WindowRoots.list()
                val start = System.nanoTime()
                tree = walker.walk(windows, windows.first())
                if (round >= 50) walks += (System.nanoTime() - start) / 1e6
            }
        }
        val read = tree ?: throw AssertionError("nothing was read")
        val wireframes = count(read)
        assertEquals("views", walker.toolkit)

        // The background thread's part: masking, and comparing with the reading before.
        val masks = ArrayList<Double>()
        val diffs = ArrayList<Double>()
        var before = masker.node(read)
        repeat(250) { round ->
            rule.runOnUiThread { cards.scrollBy(0, 40) }
            rule.waitForIdle()
            rule.runOnUiThread { tree = walker.walk(WindowRoots.list(), WindowRoots.list().first()) }
            var start = System.nanoTime()
            val node = masker.node(tree!!)
            if (round >= 50) masks += (System.nanoTime() - start) / 1e6
            start = System.nanoTime()
            Differ.diff(before, node)
            if (round >= 50) diffs += (System.nanoTime() - start) / 1e6
            before = node
        }
        var count = 0
        rule.runOnUiThread { count = views(screen) }
        say("screen: $count views, $wireframes wireframes")
        say("read on the main thread: median %.2f ms, 95th %.2f ms".format(median(walks), high(walks)))
        say("mask on the background thread: median %.2f ms, 95th %.2f ms".format(median(masks), high(masks)))
        say("compare on the background thread: median %.2f ms, 95th %.2f ms".format(median(diffs), high(diffs)))

        // A real recording: the first snapshot, five seconds of steady scrolling, then three of rest.
        record()
        say("first snapshot: ${events[1].toJson().length} bytes of JSON for ${latestSnapshot().size} wireframes")
        var mark = events.size
        val started = System.currentTimeMillis()
        while (System.currentTimeMillis() - started < 5000) {
            rule.runOnUiThread { cards.scrollBy(0, 30) }
            Thread.sleep(16)
        }
        settle()
        val scrolling = since(mark)
        val bytes = scrolling.sumOf { it.toJson().length }
        say("scrolling for 5 s: ${scrolling.size} events, $bytes bytes of JSON, ${bytes / 5} bytes per second")
        assertReplayMatches("views-measure")

        mark = events.size
        Thread.sleep(3000)
        say("at rest for 3 s: ${since(mark).size} events")
        assertEquals(0, since(mark).size)
        assertTrue(count > 200)
        assertEquals(emptyList<Throwable>(), errors.toList())
    }
}
