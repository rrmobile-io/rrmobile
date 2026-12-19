package io.rrmobile.demo.views.catalog.scrolling

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.drawable.Drawable
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.EdgeEffect
import android.widget.GridLayout
import androidx.appcompat.content.res.AppCompatResources
import androidx.coordinatorlayout.widget.CoordinatorLayout
import androidx.core.view.children
import androidx.dynamicanimation.animation.DynamicAnimation
import androidx.dynamicanimation.animation.SpringAnimation
import androidx.dynamicanimation.animation.SpringForce
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.lifecycleScope
import androidx.recyclerview.widget.DiffUtil
import androidx.recyclerview.widget.ItemTouchHelper
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.LinearSnapHelper
import androidx.recyclerview.widget.ListAdapter
import androidx.recyclerview.widget.RecyclerView
import com.google.android.material.behavior.SwipeDismissBehavior
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatScrBinding
import io.rrmobile.demo.databinding.ViewsCatScrSwipeRowBinding
import io.rrmobile.demo.views.catalog.components.DemoRowsAdapter
import io.rrmobile.demo.views.catalog.components.choices
import io.rrmobile.demo.views.ui.dp
import io.rrmobile.demo.views.ui.themeColor
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.abs
import kotlin.math.roundToInt
import androidx.appcompat.R as AppCompatR
import com.google.android.material.R as MaterialR

// SCR-10: pull to refresh.

internal fun setUpPullToRefresh(binding: ViewsCatScrBinding, state: ScrollingState, viewOwner: LifecycleOwner) {
    val context = binding.root.context
    val box = binding.scr10Box
    val list = binding.scr10List

    // The newest refresh is the first row, then the twelve rows the list starts with.
    val rows = LabelRowsAdapter(
        count = state.refreshes + 12,
        tone = { if (it < state.refreshes) 1 else 0 },
        label = { if (it < state.refreshes) "Added by refresh ${state.refreshes - it}" else "Row ${it - state.refreshes + 1}" },
    )
    list.adapter = rows

    box.setColorSchemeColors(context.themeColor(AppCompatR.attr.colorPrimary), context.themeColor(MaterialR.attr.colorTertiary))
    box.setProgressBackgroundColorSchemeColor(context.themeColor(MaterialR.attr.colorSurfaceContainerHigh))
    // The page around the list scrolls too. If the layout offered it the pull first, as nested
    // scrolling does, the page would move and the arrow would never show.
    box.isNestedScrollingEnabled = false

    var refresh: Job? = null
    val startRefresh = {
        if (refresh?.isActive != true) {
            box.isRefreshing = true
            refresh = viewOwner.lifecycleScope.launch {
                delay(2000)
                state.refreshes += 1
                rows.count += 1
                rows.notifyItemInserted(0)
                // The new row is the first one. Show it, wherever the list was.
                list.scrollToPosition(0)
                box.isRefreshing = false
            }
        }
    }
    box.setOnRefreshListener { startRefresh() }
    binding.scr10Refresh.setOnClickListener { startRefresh() }
}

// SCR-11: rows that are swiped away, and a card that is thrown away.

private class SwipeRowsAdapter : ListAdapter<String, SwipeRowsAdapter.Holder>(Names) {

    class Holder(val binding: ViewsCatScrSwipeRowBinding) : RecyclerView.ViewHolder(binding.root)

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsCatScrSwipeRowBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        holder.binding.scr11RowTitle.text = getItem(position)
    }

    private object Names : DiffUtil.ItemCallback<String>() {
        override fun areItemsTheSame(oldItem: String, newItem: String): Boolean = oldItem == newItem
        override fun areContentsTheSame(oldItem: String, newItem: String): Boolean = true
    }
}

/**
 * Lets a row be swiped off to either side, and draws what shows behind it on the way: a color
 * and an icon, archive toward the end and delete toward the start. Nothing of it is a view.
 */
private class SwipeAwayCallback(
    context: Context,
    private val onSwiped: (position: Int, towardEnd: Boolean) -> Unit,
) : ItemTouchHelper.SimpleCallback(0, ItemTouchHelper.START or ItemTouchHelper.END) {

    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val bounds = RectF()
    private val corner = context.dp(16f)
    private val inset = context.dp(20)
    private val iconSize = context.dp(24)
    private val archiveColor = context.themeColor(MaterialR.attr.colorTertiaryContainer)
    private val deleteColor = context.themeColor(MaterialR.attr.colorErrorContainer)
    private val archiveIcon = icon(context, R.drawable.ic_check, MaterialR.attr.colorOnTertiaryContainer)
    private val deleteIcon = icon(context, R.drawable.ic_delete, MaterialR.attr.colorOnErrorContainer)

    private fun icon(context: Context, drawable: Int, color: Int): Drawable =
        AppCompatResources.getDrawable(context, drawable)!!.mutate().apply { setTint(context.themeColor(color)) }

    override fun onMove(list: RecyclerView, holder: RecyclerView.ViewHolder, target: RecyclerView.ViewHolder): Boolean = false

    override fun onSwiped(holder: RecyclerView.ViewHolder, direction: Int) {
        val position = holder.bindingAdapterPosition
        if (position != RecyclerView.NO_POSITION) onSwiped(position, direction == ItemTouchHelper.END)
    }

    override fun onChildDraw(
        canvas: Canvas,
        list: RecyclerView,
        holder: RecyclerView.ViewHolder,
        dX: Float,
        dY: Float,
        actionState: Int,
        isCurrentlyActive: Boolean,
    ) {
        val row = holder.itemView
        if (dX != 0f) {
            val toTheRight = dX > 0
            val towardEnd = toTheRight != (list.layoutDirection == View.LAYOUT_DIRECTION_RTL)
            paint.color = if (towardEnd) archiveColor else deleteColor
            bounds.set(row.left.toFloat(), row.top.toFloat(), row.right.toFloat(), row.bottom.toFloat())
            canvas.drawRoundRect(bounds, corner, corner, paint)

            // The icon sits at the side the row has left.
            val icon = if (towardEnd) archiveIcon else deleteIcon
            val left = if (toTheRight) row.left + inset else row.right - inset - iconSize
            val top = row.top + (row.height - iconSize) / 2
            icon.setBounds(left, top, left + iconSize, top + iconSize)
            icon.draw(canvas)
        }
        super.onChildDraw(canvas, list, holder, dX, dY, actionState, isCurrentlyActive)
    }
}

internal fun setUpSwipeToDismiss(binding: ViewsCatScrBinding, state: ScrollingState) {
    val rows = SwipeRowsAdapter()
    binding.scr11List.adapter = rows
    val card = binding.scr11Card

    val show = {
        rows.submitList(state.swipeRows)
        binding.scr11Last.text = state.swipeLast
        binding.scr11CardLast.text = if (state.cardThrownAway) "Card thrown away" else "Card in place"
        if (state.cardThrownAway) {
            card.visibility = View.INVISIBLE
        } else {
            // The behavior moved the card and made it fade: put it back where the layout has it.
            card.alpha = 1f
            card.visibility = View.VISIBLE
            card.requestLayout()
        }
    }

    ItemTouchHelper(
        SwipeAwayCallback(binding.root.context) { position, towardEnd ->
            val row = rows.currentList[position]
            state.swipeLast = "$row ${if (towardEnd) "archived" else "deleted"}"
            state.swipeRows -= row
            show()
        },
    ).attachToRecyclerView(binding.scr11List)

    val throwAway = SwipeDismissBehavior<View>()
    throwAway.setSwipeDirection(SwipeDismissBehavior.SWIPE_DIRECTION_ANY)
    throwAway.listener = object : SwipeDismissBehavior.OnDismissListener {
        override fun onDismiss(view: View) {
            state.cardThrownAway = true
            show()
        }

        override fun onDragStateChanged(dragState: Int) = Unit
    }
    (card.layoutParams as CoordinatorLayout.LayoutParams).behavior = throwAway

    binding.scr11Reset.setOnClickListener {
        state.swipeRows = ScrollingState.SwipeRows
        state.swipeLast = ScrollingState.NothingSwiped
        state.cardThrownAway = false
        show()
    }
    show()
}

// SCR-12: scroll bars. What makes each sample is in the layout; this only fills the lists.

internal fun setUpScrollbars(binding: ViewsCatScrBinding) {
    binding.scr12Vertical.adapter = DemoRowsAdapter(count = 60)
    addBlocks(binding.scr12HorizontalRow, itemId = R.id.scr_12_block, count = 20, widthDp = 72, heightDp = 48)
    addLines(binding.scr12ThumbColumn, count = 30)
    // The fast scroller's thumb is as long as the part of the list on screen is of the whole
    // list, so a list of thousands of rows would have a thumb too small to take hold of.
    binding.scr12Fast.adapter = DemoRowsAdapter(count = 40)
    addLines(binding.scr12IndicatorsColumn, count = 30)
}

// SCR-13: what a list does past its ends, and after the finger lets go.

/**
 * The list's own overscroll effect: nothing is drawn at the edge. The rows move with the pull
 * and spring back when the finger lets go.
 */
private class SpringEdgeEffectFactory : RecyclerView.EdgeEffectFactory() {

    override fun createEdgeEffect(list: RecyclerView, direction: Int): EdgeEffect = object : EdgeEffect(list.context) {

        /** Rows move down at the top edge and up at the bottom edge. */
        private val sign = if (direction == DIRECTION_BOTTOM) -1 else 1

        override fun onPull(deltaDistance: Float) = onPull(deltaDistance, 0.5f)

        override fun onPull(deltaDistance: Float, displacement: Float) {
            val shift = sign * list.height * deltaDistance * 0.4f
            list.children.forEach { it.translationY += shift }
        }

        override fun onRelease() = springBack(startVelocity = 0f)

        /** A fling reached the end of the list: the rows take its speed and swing out and back. */
        override fun onAbsorb(velocity: Int) = springBack(startVelocity = sign * velocity * 0.5f)

        private fun springBack(startVelocity: Float) {
            list.children.forEach { row ->
                SpringAnimation(row, DynamicAnimation.TRANSLATION_Y, 0f).apply {
                    spring.dampingRatio = SpringForce.DAMPING_RATIO_LOW_BOUNCY
                    spring.stiffness = SpringForce.STIFFNESS_LOW
                    setStartVelocity(startVelocity)
                }.start()
            }
        }

        override fun draw(canvas: Canvas): Boolean = false

        override fun isFinished(): Boolean = true
    }
}

/** Stops the list with a row at its top edge, as the Compose row's "Snap to a row" does. */
private class StartSnapHelper : LinearSnapHelper() {

    override fun calculateDistanceToFinalSnap(layoutManager: RecyclerView.LayoutManager, targetView: View): IntArray =
        intArrayOf(0, layoutManager.getDecoratedTop(targetView) - layoutManager.paddingTop)

    override fun findSnapView(layoutManager: RecyclerView.LayoutManager): View? {
        // At the end of the list the last rows stay where they are; a snap would hide them again.
        val linear = layoutManager as? LinearLayoutManager
        if (linear != null && linear.findLastCompletelyVisibleItemPosition() == linear.itemCount - 1) return null
        return (0 until layoutManager.childCount)
            .mapNotNull { layoutManager.getChildAt(it) }
            .minByOrNull { abs(layoutManager.getDecoratedTop(it) - layoutManager.paddingTop) }
    }
}

/** Takes every fling and does nothing with it: the list stops where the finger lets go. */
private object NoFling : RecyclerView.OnFlingListener() {
    override fun onFling(velocityX: Int, velocityY: Int): Boolean = true
}

internal fun setUpOverscrollAndFling(binding: ViewsCatScrBinding, state: ScrollingState) {
    val list = binding.scr13List
    list.adapter = DemoRowsAdapter(count = 40)

    binding.scr13Overscroll.choices(selected = state.overscroll) { choice ->
        state.overscroll = choice
        list.overScrollMode = if (choice == 1) View.OVER_SCROLL_NEVER else View.OVER_SCROLL_ALWAYS
        list.edgeEffectFactory = if (choice == 2) SpringEdgeEffectFactory() else RecyclerView.EdgeEffectFactory()
    }

    val snap = StartSnapHelper()
    binding.scr13Fling.choices(selected = state.fling) { choice ->
        state.fling = choice
        snap.attachToRecyclerView(null)
        list.onFlingListener = null
        when (choice) {
            1 -> snap.attachToRecyclerView(list)
            2 -> list.onFlingListener = NoFling
        }
    }
}

// SCR-15: a sheet that scrolls in two directions.

private const val SheetColumns = 10
private const val SheetRows = 16

/** Fills a grid with the sheet's 160 cells, named as a spreadsheet's: A1 to J16. */
private fun addSheet(grid: GridLayout) {
    addBlocks(
        grid,
        itemId = R.id.scr_15_cell,
        count = SheetColumns * SheetRows,
        widthDp = 80,
        heightDp = 48,
        tone = { it % SheetColumns + it / SheetColumns },
        label = { "${'A' + it % SheetColumns}${it / SheetColumns + 1}" },
    )
}

internal fun setUpTwoDirections(binding: ViewsCatScrBinding) {
    addSheet(binding.scr15NestedSheet)
    addSheet(binding.scr15AreaSheet)

    val density = binding.root.resources.displayMetrics.density
    var shown = ""
    val showPosition = { across: Int, down: Int ->
        val text = "Moved ${(across / density).roundToInt()} dp across, ${(down / density).roundToInt()} dp down"
        // The view reports every step of a drag; the line changes only when its text does.
        if (text != shown) {
            shown = text
            binding.scr15Position.text = text
        }
    }
    binding.scr15Area.onMoved = showPosition
    showPosition(0, 0)
}
