package io.rrmobile.demo.views.catalog.sdk

import android.animation.Animator
import android.animation.ArgbEvaluator
import android.animation.ObjectAnimator
import android.animation.ValueAnimator
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.View
import android.view.animation.LinearInterpolator
import android.widget.FrameLayout
import android.widget.LinearLayout
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import androidx.recyclerview.widget.LinearLayoutManager
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatSdk07StressBinding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.views.catalog.components.DemoRowsAdapter
import io.rrmobile.demo.views.catalog.components.DemoScreenFragment
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import java.util.Locale
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import com.google.android.material.R as MaterialR

private const val TILES = 12
private const val ROWS = 2_000

/**
 * SDK-07: a screen that changes on every frame, to see what recording it costs. Twelve tiles
 * turn, grow and change color, a progress bar runs without end, and a long list scrolls by
 * itself. Nothing moves until the switch is on. The switch keeps its own state when the
 * activity is made again.
 */
class StressTestFragment : DemoScreenFragment(title = "Stress test", route = "sdk/stress-test", content = R.layout.views_cat_sdk_07_stress) {

    private var binding: ViewsCatSdk07StressBinding? = null
    private var tiles: List<View> = emptyList()
    private var animators: List<Animator> = emptyList()

    // Moves the list by a few pixels every frame, and turns back at either end.
    private var direction = 1
    private val scroller = object : Runnable {
        override fun run() {
            val list = binding?.sdk07List ?: return
            if (!list.canScrollVertically(direction)) direction = -direction
            // About 600 dp a second.
            list.scrollBy(0, direction * list.context.dp(10))
            list.postOnAnimation(this)
        }
    }

    override fun onDemoCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatSdk07StressBinding.bind(content)
        this.binding = binding
        tiles = makeTiles(binding)
        binding.sdk07List.layoutManager = LinearLayoutManager(content.context)
        binding.sdk07List.adapter = DemoRowsAdapter(ROWS)
        binding.sdk07Run.setOnCheckedChangeListener { _, running -> showRunning(running) }
        showRates()
    }

    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        // The switch has its state back now.
        binding?.let { showRunning(it.sdk07Run.isChecked) }
    }

    override fun onDestroyView() {
        showRunning(false)
        tiles = emptyList()
        binding = null
        super.onDestroyView()
    }

    /**
     * Twelve tiles in three lines of four, each in a cell of the same width. A turning, growing
     * tile reaches past its cell, so nothing on the way up clips it.
     */
    private fun makeTiles(binding: ViewsCatSdk07StressBinding): List<View> {
        val context = binding.root.context
        val size = context.dp(56)
        binding.sdk07Stress.clipChildren = false
        binding.sdk07Tiles.clipChildren = false
        return (0 until TILES / 4).flatMap { line ->
            val row = LinearLayout(context).apply {
                orientation = LinearLayout.HORIZONTAL
                clipChildren = false
                clipToPadding = false
                if (line > 0) setPadding(0, context.dp(8), 0, 0)
            }
            binding.sdk07Tiles.addView(row)
            (0 until 4).map {
                val cell = FrameLayout(context).apply { clipChildren = false }
                row.addView(cell, LinearLayout.LayoutParams(0, size, 1f))
                val tile = View(context).apply {
                    id = R.id.sdk_07_tile
                    background = GradientDrawable().apply {
                        cornerRadius = context.dp(12f)
                        setColor(context.themeColor(MaterialR.attr.colorPrimaryContainer))
                    }
                }
                cell.addView(tile, FrameLayout.LayoutParams(size, size, android.view.Gravity.CENTER))
                tile
            }
        }
    }

    private fun showRunning(running: Boolean) {
        val binding = binding ?: return
        animators.forEach { it.cancel() }
        animators = emptyList()
        binding.sdk07List.removeCallbacks(scroller)
        binding.sdk07Progress.visibility = if (running) View.VISIBLE else View.GONE
        val context = binding.root.context
        val still = context.themeColor(MaterialR.attr.colorPrimaryContainer)
        if (!running) {
            tiles.forEach { tile ->
                tile.rotation = 0f
                tile.scaleX = 1f
                tile.scaleY = 1f
                (tile.background as GradientDrawable).setColor(still)
            }
            return
        }
        val accent = context.themeColor(MaterialR.attr.colorTertiary)
        animators = tiles.flatMapIndexed { index, tile ->
            val turn = ObjectAnimator.ofFloat(tile, View.ROTATION, 0f, 360f).apply {
                duration = 1_400L + index * 90L
                interpolator = LinearInterpolator()
            }
            val grow = ValueAnimator.ofFloat(0.7f, 1.1f).apply {
                duration = 700L + index * 40L
                repeatMode = ValueAnimator.REVERSE
                addUpdateListener {
                    tile.scaleX = it.animatedValue as Float
                    tile.scaleY = it.animatedValue as Float
                }
            }
            val color = ValueAnimator.ofObject(ArgbEvaluator(), still, accent).apply {
                duration = 1_000L + index * 60L
                repeatMode = ValueAnimator.REVERSE
                addUpdateListener { (tile.background as GradientDrawable).setColor(it.animatedValue as Int) }
            }
            listOf(turn, grow, color)
        }
        animators.forEach {
            (it as ValueAnimator).repeatCount = ValueAnimator.INFINITE
            it.start()
        }
        binding.sdk07List.postOnAnimation(scroller)
    }

    /**
     * What the recorder emitted in the last second. Its box carries rr-block, like the live log:
     * it changes because of events, so recording it would add events of its own.
     */
    private fun showRates() {
        viewLifecycleOwner.lifecycleScope.launch {
            viewLifecycleOwner.repeatOnLifecycle(Lifecycle.State.STARTED) {
                var events = Recording.events
                var bytes = Recording.bytes
                while (true) {
                    delay(1_000)
                    val nowEvents = Recording.events
                    val nowBytes = Recording.bytes
                    binding?.sdk07Rates?.text = String.format(
                        Locale.US,
                        "%d events/s, %s/s. In total %d events, %s.",
                        nowEvents - events,
                        formatBytes(nowBytes - bytes),
                        nowEvents,
                        formatBytes(nowBytes),
                    )
                    events = nowEvents
                    bytes = nowBytes
                }
            }
        }
    }
}
