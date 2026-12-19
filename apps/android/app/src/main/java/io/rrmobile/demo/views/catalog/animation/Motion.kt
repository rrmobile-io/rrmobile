package io.rrmobile.demo.views.catalog.animation

import android.os.Bundle
import android.view.View
import android.widget.TextView
import androidx.constraintlayout.helper.widget.Carousel
import androidx.constraintlayout.motion.widget.MotionLayout
import androidx.constraintlayout.motion.widget.TransitionAdapter
import io.rrmobile.demo.databinding.ViewsCatAniV05Binding
import io.rrmobile.demo.databinding.ViewsCatAniV08Binding
import io.rrmobile.demo.shop.data.ShopData
import java.util.Locale

private const val KEY_V05_PROGRESS = "ani_v05_progress"
private const val KEY_V08_INDEX = "ani_v08_index"

/**
 * ANI-V05: a MotionLayout whose children get their places from the scene in
 * xml/views_cat_ani_v05_scene.xml and one progress value. A swipe on the card, or the buttons,
 * move the progress; the result line follows it.
 */
internal class MotionLayoutRow(private val row: ViewsCatAniV05Binding, saved: Bundle) : AniRow() {

    private val start = saved.getFloat(KEY_V05_PROGRESS, 0f)

    init {
        val motion = row.aniV05Motion
        row.aniV05Card.keepFromBackGesture()
        motion.addTransitionListener(object : TransitionAdapter() {
            override fun onTransitionChange(motionLayout: MotionLayout, startId: Int, endId: Int, progress: Float) = show(progress)
            override fun onTransitionCompleted(motionLayout: MotionLayout, currentId: Int) = show(motionLayout.progress)
        })
        row.aniV05ToStart.setOnClickListener { motion.transitionToStart() }
        row.aniV05ToEnd.setOnClickListener { motion.transitionToEnd() }
        // A swipe that ends half way runs on to one of the sets, so the progress at rest is 0 or 1.
        if (start > 0f) motion.progress = start
        show(start)
    }

    override fun save(out: Bundle) = out.putFloat(KEY_V05_PROGRESS, if (row.aniV05Motion.progress >= 0.5f) 1f else 0f)

    private fun show(progress: Float) {
        val value = String.format(Locale.ROOT, "%.2f", progress)
        row.aniV05State.text = when (progress) {
            0f -> "At the start set. Progress: $value"
            1f -> "At the end set. Progress: $value"
            else -> "On the way. Progress: $value"
        }
    }
}

/**
 * ANI-V08: the Carousel helper of ConstraintLayout. Five views of a MotionLayout show eight
 * products. A swipe, or the buttons, run the forward or the backward transition of the scene in
 * xml/views_cat_ani_v08_scene.xml; when it ends, the helper jumps back to the start set and its
 * Carousel.Adapter fills the same five views with the items around the new one.
 */
internal class CarouselRow(private val row: ViewsCatAniV08Binding, saved: Bundle) : AniRow() {

    private val items = ShopData.products.take(8)
    private var index = saved.getInt(KEY_V08_INDEX, 0)

    init {
        val carousel = row.aniV08Carousel
        carousel.setAdapter(object : Carousel.Adapter {
            override fun count(): Int = items.size

            override fun populate(view: View, index: Int) {
                (view as TextView).text = items[index].name
            }

            override fun onNewItem(index: Int) {
                this@CarouselRow.index = index
                show()
            }
        })
        listOf(row.aniV08Card1, row.aniV08Card2, row.aniV08Card3, row.aniV08Card4, row.aniV08Card5).forEach { it.keepFromBackGesture() }
        if (index > 0) carousel.jumpToIndex(index)
        show()
        row.aniV08PreviousItem.setOnClickListener { if (index > 0) carousel.transitionToIndex(index - 1, SLOW.toInt()) }
        row.aniV08NextItem.setOnClickListener { if (index < items.size - 1) carousel.transitionToIndex(index + 1, SLOW.toInt()) }
    }

    override fun save(out: Bundle) = out.putInt(KEY_V08_INDEX, index)

    private fun show() {
        row.aniV08State.text = "Item ${index + 1} of ${items.size}: ${items[index].name}"
        row.aniV08PreviousItem.isEnabled = index > 0
        row.aniV08NextItem.isEnabled = index < items.size - 1
    }
}
