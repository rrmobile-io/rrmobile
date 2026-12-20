package io.rrmobile.demo.views.catalog.animation

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.view.animation.AlphaAnimation
import android.view.animation.Animation
import android.view.animation.AnimationSet
import android.view.animation.TranslateAnimation
import android.widget.BaseAdapter
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.ViewAnimator
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatAniV07AdapterItemBinding
import io.rrmobile.demo.databinding.ViewsCatAniV07Binding
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.shop.data.ShopData
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.loadImage

private const val KEY_FLIPPER = "ani_v07_flipper"
private const val KEY_SWITCHER = "ani_v07_switcher"
private const val KEY_ANIMATOR = "ani_v07_animator"
private const val KEY_IMAGES = "ani_v07_images"
private const val KEY_ADAPTER = "ani_v07_adapter"

/** The products the ImageSwitcher shows, by number. */
private val PHOTOS = listOf(1, 6, 11, 16)

/**
 * ANI-V07: the widgets that show one child at a time and animate the change. A ViewFlipper of
 * three cards, moved by its buttons or by itself behind a switch that is off at first; a
 * ViewSwitcher between two layouts; a ViewAnimator of four steps; an ImageSwitcher between
 * product photos; an AdapterViewFlipper over an adapter, whose animations are property animators.
 *
 * The layout gives the flipper and the animator a slide for a step forward. A step back slides
 * the other way, and right to left both turn round: those slides are made here.
 */
internal class ViewAnimatorsRow(private val row: ViewsCatAniV07Binding, saved: Bundle) : AniRow() {

    private val products = ShopData.products.take(5)
    private var photo = saved.getInt(KEY_IMAGES, 0)

    init {
        val flipper = row.aniV07Flipper
        flipper.displayedChild = saved.getInt(KEY_FLIPPER, 0)
        step(flipper, forward = true, animateOnly = true)
        row.aniV07FlipperPrevious.setOnClickListener { step(flipper, forward = false) }
        row.aniV07FlipperNext.setOnClickListener { step(flipper, forward = true) }
        row.aniV07Auto.setOnCheckedChangeListener { _, on -> flipBySelf(on) }

        val switcher = row.aniV07Switcher
        switcher.displayedChild = saved.getInt(KEY_SWITCHER, 0)
        row.aniV07SwitcherNext.setOnClickListener {
            switcher.showNext()
            showStates()
        }

        val animator = row.aniV07Animator
        animator.displayedChild = saved.getInt(KEY_ANIMATOR, 0)
        row.aniV07AnimatorPrevious.setOnClickListener { step(animator, forward = false) }
        row.aniV07AnimatorNext.setOnClickListener { step(animator, forward = true) }

        val images = row.aniV07Images
        images.setFactory {
            ImageView(images.context).apply {
                id = R.id.ani_v07_image
                scaleType = ImageView.ScaleType.FIT_CENTER
                val inset = context.dp(12)
                setPadding(inset, inset, inset, inset)
                layoutParams = FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
            }
        }
        showPhoto(images.currentView as ImageView)
        row.aniV07ImagesNext.setOnClickListener {
            photo = (photo + 1) % PHOTOS.size
            showPhoto(images.nextView as ImageView)
            images.showNext()
            showStates()
        }

        val adapter = row.aniV07Adapter
        adapter.adapter = Products()
        adapter.displayedChild = saved.getInt(KEY_ADAPTER, 0)
        row.aniV07AdapterPrevious.setOnClickListener {
            adapter.showPrevious()
            showStates()
        }
        row.aniV07AdapterNext.setOnClickListener {
            adapter.showNext()
            showStates()
        }
        showStates()
    }

    override fun save(out: Bundle) {
        out.putInt(KEY_FLIPPER, row.aniV07Flipper.displayedChild)
        out.putInt(KEY_SWITCHER, row.aniV07Switcher.displayedChild)
        out.putInt(KEY_ANIMATOR, row.aniV07Animator.displayedChild)
        out.putInt(KEY_IMAGES, photo)
        out.putInt(KEY_ADAPTER, row.aniV07Adapter.displayedChild)
    }

    override fun restored() = flipBySelf(row.aniV07Auto.isChecked)

    override fun destroy() = row.aniV07Flipper.stopFlipping()

    private fun flipBySelf(on: Boolean) {
        val flipper = row.aniV07Flipper
        flipper.isAutoStart = on
        if (on) {
            step(flipper, forward = true, animateOnly = true)
            flipper.startFlipping()
        } else {
            flipper.stopFlipping()
        }
        row.aniV07FlipperPrevious.isEnabled = !on
        row.aniV07FlipperNext.isEnabled = !on
        showStates()
    }

    /**
     * Sets the slides of [animator] for a step [forward] or back, and takes the step unless
     * [animateOnly]. The coming child's slide tells the result lines when it starts, so a
     * ViewFlipper that flips by itself updates them too.
     */
    private fun step(animator: ViewAnimator, forward: Boolean, animateOnly: Boolean = false) {
        // The new child comes from the end going forward, from the start going back.
        val from = if (forward) 1f else -1f
        val towards = from * animator.side
        animator.inAnimation = slide(towards, 0f, 0f, 1f).apply {
            setAnimationListener(object : Animation.AnimationListener {
                override fun onAnimationStart(animation: Animation) = showStates()
                override fun onAnimationEnd(animation: Animation) = Unit
                override fun onAnimationRepeat(animation: Animation) = Unit
            })
        }
        animator.outAnimation = slide(0f, -towards, 1f, 0f)
        if (animateOnly) return
        if (forward) animator.showNext() else animator.showPrevious()
        showStates()
    }

    private fun slide(fromX: Float, toX: Float, fromAlpha: Float, toAlpha: Float): Animation = AnimationSet(true).apply {
        addAnimation(
            TranslateAnimation(
                Animation.RELATIVE_TO_SELF, fromX, Animation.RELATIVE_TO_SELF, toX,
                Animation.RELATIVE_TO_SELF, 0f, Animation.RELATIVE_TO_SELF, 0f,
            ),
        )
        addAnimation(AlphaAnimation(fromAlpha, toAlpha))
        duration = SLOW
    }

    private fun showPhoto(image: ImageView) {
        val product = ShopData.product(PHOTOS[photo])
        image.contentDescription = product.name
        image.loadImage(DemoImages.product(product.number))
    }

    private fun showStates() {
        val flipping = if (row.aniV07Auto.isChecked) ", flipping by itself" else ""
        row.aniV07FlipperState.text = "Card ${row.aniV07Flipper.displayedChild + 1} of 3$flipping"
        row.aniV07SwitcherState.text = if (row.aniV07Switcher.displayedChild == 0) "Signed out is shown" else "Signed in is shown"
        row.aniV07AnimatorState.text = "Step ${row.aniV07Animator.displayedChild + 1} of 4"
        row.aniV07ImagesState.text = "Photo ${photo + 1} of ${PHOTOS.size}: ${ShopData.product(PHOTOS[photo]).name}"
        val shown = row.aniV07Adapter.displayedChild
        row.aniV07AdapterState.text = "Product ${shown + 1} of ${products.size}: ${products[shown].name}"
    }

    /** The five products of the AdapterViewFlipper. Every child shares the ID `ani_v07_adapter_item`. */
    private inner class Products : BaseAdapter() {
        override fun getCount(): Int = products.size
        override fun getItem(position: Int): Any = products[position]
        override fun getItemId(position: Int): Long = products[position].number.toLong()

        override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
            val item = convertView?.let { ViewsCatAniV07AdapterItemBinding.bind(it) }
                ?: ViewsCatAniV07AdapterItemBinding.inflate(LayoutInflater.from(parent.context), parent, false)
            item.root.tone = position
            item.root.text = products[position].name
            return item.root
        }
    }
}
