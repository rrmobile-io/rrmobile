package io.rrmobile.demo.views.catalog.animation

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.view.animation.Animation
import android.view.animation.AnimationUtils
import android.view.animation.LayoutAnimationController
import android.view.animation.RotateAnimation
import android.view.animation.TranslateAnimation
import android.widget.BaseAdapter
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatAniV01Binding
import io.rrmobile.demo.databinding.ViewsCatAniV02Binding
import io.rrmobile.demo.databinding.ViewsCatAniV03Binding
import io.rrmobile.demo.databinding.ViewsCatAniV03CellBinding
import io.rrmobile.demo.views.ui.dp
import kotlin.math.roundToInt

private const val KEY_V01_PLAYS = "ani_v01_plays"
private const val KEY_V01_MOVED = "ani_v01_moved"
private const val KEY_V01_TAPS = "ani_v01_taps"
private const val KEY_V02_PRESSES = "ani_v02_presses"
private const val KEY_V03_FILLS = "ani_v03_fills"

/** How far the fillAfter block of ANI-V01 is drawn from where it is, in dp. */
private const val FILL_SHIFT_DP = 160f

/**
 * ANI-V01: the old view animations of android.view.animation, from XML and from code. They
 * change only how the parent draws the view, so while they run the view's own translation,
 * rotation, scale and alpha, and its touch area, stay as they were: the result line reads them.
 * The fillAfter block stays drawn where its animation ended, while it is still where it was.
 */
internal class ViewAnimationsRow(private val row: ViewsCatAniV01Binding, saved: Bundle) : AniRow() {

    private var plays = saved.getInt(KEY_V01_PLAYS, 0)
    private var moved = saved.getBoolean(KEY_V01_MOVED, false)
    private var taps = saved.getInt(KEY_V01_TAPS, 0)

    init {
        if (plays > 0) row.aniV01State.text = played()
        row.aniV01Play.setOnClickListener { play() }

        if (moved) fill(animate = false)
        showFill()
        row.aniV01FillMove.setOnClickListener {
            moved = !moved
            fill(animate = true)
            showFill()
        }
        row.aniV01FillAfter.setOnClickListener {
            taps++
            showFill()
        }
    }

    override fun save(out: Bundle) {
        out.putInt(KEY_V01_PLAYS, plays)
        out.putBoolean(KEY_V01_MOVED, moved)
        out.putInt(KEY_V01_TAPS, taps)
    }

    override fun destroy() {
        listOf(row.aniV01Alpha, row.aniV01Scale, row.aniV01Translate, row.aniV01Rotate, row.aniV01Set).forEach { it.clearAnimation() }
    }

    private fun play() {
        val context = row.root.context
        row.aniV01Alpha.startAnimation(AnimationUtils.loadAnimation(context, R.anim.views_cat_ani_v01_alpha))
        row.aniV01Scale.startAnimation(AnimationUtils.loadAnimation(context, R.anim.views_cat_ani_v01_scale))

        val translate = row.aniV01Translate
        translate.startAnimation(
            TranslateAnimation(
                Animation.RELATIVE_TO_SELF, 0f, Animation.RELATIVE_TO_SELF, 0.6f * translate.side,
                Animation.RELATIVE_TO_SELF, 0f, Animation.RELATIVE_TO_SELF, 0f,
            ).apply {
                duration = SLOW
                repeatCount = 1
                repeatMode = Animation.REVERSE
                setAnimationListener(object : Animation.AnimationListener {
                    override fun onAnimationStart(animation: Animation) = Unit
                    override fun onAnimationEnd(animation: Animation) = Unit

                    // At the turn the block is drawn furthest from its place.
                    override fun onAnimationRepeat(animation: Animation) {
                        row.aniV01State.text = "At the turn: the Translate block is drawn moved, and its " +
                            "translationX is ${translate.translationX}. Its left edge is still at ${translate.left} pixels"
                    }
                })
            },
        )
        row.aniV01Rotate.startAnimation(
            RotateAnimation(0f, 360f, Animation.RELATIVE_TO_SELF, 0.5f, Animation.RELATIVE_TO_SELF, 0.5f).apply {
                duration = SLOW * 2
            },
        )
        row.aniV01Set.startAnimation(
            AnimationUtils.loadAnimation(context, R.anim.views_cat_ani_v01_set).apply {
                setAnimationListener(object : Animation.AnimationListener {
                    override fun onAnimationStart(animation: Animation) = Unit
                    override fun onAnimationRepeat(animation: Animation) = Unit
                    override fun onAnimationEnd(animation: Animation) {
                        plays++
                        row.aniV01State.text = played()
                    }
                })
            },
        )
    }

    private fun played(): String {
        val set = row.aniV01Set
        return "Played ${times(plays)}. The Set block's own properties after the run: translationY " +
            "${set.translationY}, rotation ${set.rotation}, scaleX ${set.scaleX}, alpha ${set.alpha}"
    }

    private fun fill(animate: Boolean) {
        val block = row.aniV01FillAfter
        val shift = block.context.dp(FILL_SHIFT_DP) * block.side
        block.startAnimation(
            TranslateAnimation(if (moved) 0f else shift, if (moved) shift else 0f, 0f, 0f).apply {
                duration = if (animate) SLOW else 0
                fillAfter = true
            },
        )
    }

    private fun showFill() {
        val block = row.aniV01FillAfter
        row.aniV01FillMove.text = if (moved) "Move the block back" else "Move the block with fillAfter"
        val where = if (moved) {
            "Drawn ${FILL_SHIFT_DP.roundToInt()} dp to the end, where it is not: its translationX is ${block.translationX}"
        } else {
            "Where it is"
        }
        row.aniV01FillState.text = "$where. Taps on the block: $taps"
    }
}

private fun times(count: Int) = if (count == 1) "once" else "$count times"

/**
 * ANI-V02: a card whose StateListAnimator, from an animator XML with a selector, raises it and
 * grows it a little while it is pressed. The layout sets it; this only counts the presses.
 */
internal class StateListAnimatorRow(private val row: ViewsCatAniV02Binding, saved: Bundle) : AniRow() {

    private var presses = saved.getInt(KEY_V02_PRESSES, 0)

    init {
        show()
        row.aniV02Card.setOnClickListener {
            presses++
            show()
        }
    }

    override fun save(out: Bundle) = out.putInt(KEY_V02_PRESSES, presses)

    private fun show() {
        row.aniV02State.text = "Presses: $presses"
    }
}

/**
 * ANI-V03: a list and a grid whose children slide in one after another when the button refills
 * them. The layout gives them their controllers with `android:layoutAnimation`. A layout
 * animation also runs on the first layout, so the controllers are held here until the button is
 * pressed: nothing moves by itself.
 */
internal class LayoutAnimationRow(private val row: ViewsCatAniV03Binding, saved: Bundle) : AniRow() {

    private var fills = saved.getInt(KEY_V03_FILLS, 1)
    private val listAnimation: LayoutAnimationController? = row.aniV03List.layoutAnimation
    private val gridAnimation: LayoutAnimationController? = row.aniV03Grid.layoutAnimation
    private val cells = Cells()

    init {
        row.aniV03List.layoutAnimation = null
        row.aniV03Grid.layoutAnimation = null
        row.aniV03Grid.adapter = cells
        show()
        row.aniV03Refill.setOnClickListener {
            fills++
            show()
            row.aniV03List.layoutAnimation = listAnimation
            row.aniV03List.scheduleLayoutAnimation()
            // The animation starts when the list draws itself, and new texts on its children
            // alone do not make it draw again.
            row.aniV03List.invalidate()
            row.aniV03Grid.layoutAnimation = gridAnimation
            cells.notifyDataSetChanged()
            row.aniV03Grid.scheduleLayoutAnimation()
        }
    }

    override fun save(out: Bundle) = out.putInt(KEY_V03_FILLS, fills)

    private fun show() {
        listOf(row.aniV03Row1, row.aniV03Row2, row.aniV03Row3, row.aniV03Row4).forEachIndexed { index, block ->
            block.text = if (fills == 1) "Row ${index + 1}" else "Row ${index + 1}, fill $fills"
        }
        row.aniV03State.text = if (fills == 1) "Filled once, with no animation" else "Filled ${times(fills)}"
    }

    /** The six cells of the grid. Every cell shares the ID `ani_v03_cell`. */
    private inner class Cells : BaseAdapter() {
        override fun getCount(): Int = 6
        override fun getItem(position: Int): Any = position
        override fun getItemId(position: Int): Long = position.toLong()

        override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
            val cell = convertView?.let { ViewsCatAniV03CellBinding.bind(it) }
                ?: ViewsCatAniV03CellBinding.inflate(LayoutInflater.from(parent.context), parent, false)
            cell.root.tone = position
            cell.root.text = if (fills == 1) "Cell ${position + 1}" else "Cell ${position + 1}, fill $fills"
            return cell.root
        }
    }
}
