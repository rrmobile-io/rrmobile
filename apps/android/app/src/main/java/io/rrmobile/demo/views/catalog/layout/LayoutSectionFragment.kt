package io.rrmobile.demo.views.catalog.layout

import android.graphics.Rect
import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.appcompat.content.res.AppCompatResources
import androidx.constraintlayout.widget.ConstraintLayout
import androidx.constraintlayout.widget.ConstraintSet
import androidx.constraintlayout.widget.Constraints
import androidx.core.view.doOnLayout
import androidx.core.view.isInvisible
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import androidx.fragment.app.FragmentManager
import androidx.fragment.app.commit
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatLay02Binding
import io.rrmobile.demo.databinding.ViewsCatLay09Binding
import io.rrmobile.demo.databinding.ViewsCatLay12Binding
import io.rrmobile.demo.databinding.ViewsCatLay15Binding
import io.rrmobile.demo.databinding.ViewsCatLayBinding
import io.rrmobile.demo.databinding.ViewsCatLayV02Binding
import io.rrmobile.demo.databinding.ViewsCatLayV03Binding
import io.rrmobile.demo.databinding.ViewsCatLayV04Binding
import io.rrmobile.demo.databinding.ViewsCatLayV05Binding
import io.rrmobile.demo.databinding.ViewsCatLayV05ItemBinding
import io.rrmobile.demo.databinding.ViewsCatLayV06Binding
import io.rrmobile.demo.databinding.ViewsCatLayV08Binding
import io.rrmobile.demo.views.catalog.components.SectionFragment
import io.rrmobile.demo.views.catalog.components.choices
import io.rrmobile.demo.views.ui.dp
import kotlin.math.roundToInt

/**
 * Catalog section LAY: the layouts, and the attributes that size and place a view. Rows LAY-01
 * to LAY-15, as in the Compose catalog, and LAY-V01 to LAY-V08 for the layouts only Views have.
 *
 * Every row is written in XML, one layout file a row (`views_cat_lay_01.xml` and so on), because
 * the XML is what the row shows. The code here is only what a row does when it is touched: the
 * chips, switches, sliders and buttons that change a layout while you watch.
 */
class LayoutSectionFragment : SectionFragment(title = "Layout", route = "layout", content = R.layout.views_cat_lay) {

    // What the rows show that no view saves by itself.
    private var transparentTaps = 0
    private var stockCollapsed = true
    private var inPlaceholder = NOTHING
    private var constraintSetApplied = false
    private var stubInflated = false
    private var listsScrolled = false

    private var binding: ViewsCatLayBinding? = null

    /** Tells LAY-V06 that the fragment in its container changed. */
    private var containerListener: FragmentManager.OnBackStackChangedListener? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState ?: return
        transparentTaps = savedInstanceState.getInt(KEY_TAPS)
        stockCollapsed = savedInstanceState.getBoolean(KEY_STOCK, true)
        inPlaceholder = savedInstanceState.getInt(KEY_PLACEHOLDER, NOTHING)
        constraintSetApplied = savedInstanceState.getBoolean(KEY_SET)
        stubInflated = savedInstanceState.getBoolean(KEY_STUB)
        listsScrolled = savedInstanceState.getBoolean(KEY_LISTS)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(KEY_TAPS, transparentTaps)
        outState.putBoolean(KEY_STOCK, stockCollapsed)
        outState.putInt(KEY_PLACEHOLDER, inPlaceholder)
        outState.putBoolean(KEY_SET, constraintSetApplied)
        outState.putBoolean(KEY_STUB, stubInflated)
        outState.putBoolean(KEY_LISTS, listsScrolled)
    }

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatLayBinding.bind(content).also { binding = it }
        setUpAdaptiveLayout(binding.lay02)
        setUpCustomLayouts(binding.lay09)
        setUpVisibility(binding.lay12)
        binding.lay13.lay13Open.setOnClickListener { navigator.open(WindowInsetsFragment()) }
        setUpConstraints(binding.lay15)
        setUpTable(binding.layV02)
        setUpHelpers(binding.layV03)
        setUpStubAndIncludes(binding.layV04)
        setUpClipping(binding.layV05)
        setUpFragmentContainer(binding.layV06)
        setUpOverlays(binding.layV08)
    }

    /** The sliders have their saved values back: what they set follows. */
    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        val binding = binding ?: return
        moveGuide(binding.layV03)
        clipBlock(binding.layV05)
    }

    override fun onDestroyView() {
        super.onDestroyView()
        containerListener?.let(childFragmentManager::removeOnBackStackChangedListener)
        containerListener = null
        binding = null
    }

    /** LAY-02: the chips set the width of the frame, and the layout inside says what it read. */
    private fun setUpAdaptiveLayout(row: ViewsCatLay02Binding) {
        row.lay02Content.onWidthRead = { widthDp, sideBySide ->
            row.lay02MaxWidth.text = "Width given: $widthDp dp"
            row.lay02Text.text = if (sideBySide) "Text beside it" else "Text below it"
        }
        row.lay02Width.choices(selected = 2) { index ->
            row.lay02Box.updateLayoutParams {
                width = when (index) {
                    0 -> requireContext().dp(140)
                    1 -> requireContext().dp(220)
                    else -> ViewGroup.LayoutParams.MATCH_PARENT
                }
            }
        }
    }

    /** LAY-09: the lower block says which width its parent gave it. */
    private fun setUpCustomLayouts(row: ViewsCatLay09Binding) {
        row.lay09Subcompose.onWidthGiven = { widthDp -> row.lay09Lower.text = "Told: $widthDp dp" }
    }

    /** LAY-12: one switch shows and hides the invisible, the gone and the transparent block. */
    private fun setUpVisibility(row: ViewsCatLay12Binding) {
        fun show(shown: Boolean) {
            row.lay12Hidden.isInvisible = !shown
            row.lay12Gone.isVisible = shown
            row.lay12Transparent.alpha = if (shown) 1f else 0f
        }
        show(row.lay12Switch.isChecked)
        row.lay12Switch.setOnCheckedChangeListener { _, checked -> show(checked) }

        row.lay12Result.text = "Taps on D: $transparentTaps"
        row.lay12Transparent.setOnClickListener {
            transparentTaps++
            row.lay12Result.text = "Taps on D: $transparentTaps"
        }
    }

    /** LAY-15: the chips set the style of the chain, and the switch hides the Group's views. */
    private fun setUpConstraints(row: ViewsCatLay15Binding) {
        row.lay15Chain.choices(selected = 1) { index ->
            // The style of a chain is kept by its first view.
            row.lay15Edit.updateLayoutParams<ConstraintLayout.LayoutParams> {
                horizontalChainStyle = when (index) {
                    0 -> ConstraintLayout.LayoutParams.CHAIN_SPREAD
                    1 -> ConstraintLayout.LayoutParams.CHAIN_SPREAD_INSIDE
                    else -> ConstraintLayout.LayoutParams.CHAIN_PACKED
                }
            }
        }
        row.lay15Group.isVisible = row.lay15GroupSwitch.isChecked
        row.lay15GroupSwitch.setOnCheckedChangeListener { _, checked -> row.lay15Group.isVisible = checked }
    }

    /** LAY-V02: the button brings the collapsed Stock column back, and collapses it again. */
    private fun setUpTable(row: ViewsCatLayV02Binding) {
        fun show() {
            row.layV02Table.setColumnCollapsed(STOCK_COLUMN, stockCollapsed)
            row.layV02Toggle.text = if (stockCollapsed) "Show the Stock column" else "Collapse the Stock column"
        }
        show()
        row.layV02Toggle.setOnClickListener {
            stockCollapsed = !stockCollapsed
            show()
        }
    }

    /** LAY-V03: the helpers of ConstraintLayout that something on the screen changes. */
    private fun setUpHelpers(row: ViewsCatLayV03Binding) {
        // Layer: its rotation turns the three views it names, around their common center.
        fun turn(turned: Boolean) {
            row.layV03Layer.rotation = if (turned) LAYER_ROTATION else 0f
        }
        turn(row.layV03LayerSwitch.isChecked)
        row.layV03LayerSwitch.setOnCheckedChangeListener { _, checked -> turn(checked) }

        // Placeholder: it shows the view whose ID it is given, in its own place.
        val movable = listOf(row.layV03PlaceA, row.layV03PlaceB, row.layV03PlaceC)
        fun place() {
            val content = movable.getOrNull(inPlaceholder)
            row.layV03Placeholder.setContentId(content?.id ?: View.NO_ID)
            // A placeholder that is emptied asks for no layout pass, and the view that was in it
            // would stay there. The layout works its constraints out again when a child asks.
            movable.forEach { it.requestLayout() }
            row.layV03PlaceholderResult.text = "In the placeholder: ${content?.text ?: "nothing"}"
        }
        place()
        movable.forEachIndexed { index, block ->
            block.setOnClickListener {
                inPlaceholder = if (inPlaceholder == index) NOTHING else index
                place()
            }
        }

        // ReactiveGuide: it moves when the value it listens to changes.
        moveGuide(row)
        row.layV03GuideSlider.addOnChangeListener { _, _, _ -> moveGuide(row) }

        // ConstraintSet: one is read from the layout as it is, the other from a Constraints
        // element in a layout file of its own.
        val asWritten = ConstraintSet().apply { clone(row.layV03SetLayout) }
        val fromElement = ConstraintSet().apply {
            clone(LayoutInflater.from(requireContext()).inflate(R.layout.views_cat_lay_v03_set, null) as Constraints)
        }
        fun constrain() {
            (if (constraintSetApplied) fromElement else asWritten).applyTo(row.layV03SetLayout)
            row.layV03SetApply.text =
                if (constraintSetApplied) "Back to the layout's own constraints" else "Apply the ConstraintSet"
        }
        constrain()
        row.layV03SetApply.setOnClickListener {
            constraintSetApplied = !constraintSetApplied
            constrain()
        }
    }

    private fun moveGuide(row: ViewsCatLayV03Binding) {
        val begin = requireContext().dp(row.layV03GuideSlider.value).roundToInt()
        ConstraintLayout.getSharedValues().fireNewValue(R.id.lay_v03_guide_value, begin)
    }

    /** LAY-V04: the button inflates the stub; the two includes get a text each. */
    private fun setUpStubAndIncludes(row: ViewsCatLayV04Binding) {
        fun inflate() {
            // A stub that has inflated its layout is no longer in the tree.
            if (row.layV04Stub.parent != null) row.layV04Stub.inflate()
            row.layV04Inflate.isEnabled = false
            row.layV04Result.text = "The stub is gone. Its layout is in its place"
        }
        if (stubInflated) {
            inflate()
        } else {
            row.layV04Result.text = "The stub is in the tree. It has no size and draws nothing"
            row.layV04Inflate.setOnClickListener {
                stubInflated = true
                inflate()
            }
        }
        row.layV04Second.layV04CardBlock.tone = 1
        row.layV04Second.layV04CardTitle.text = "Order 1043"
        row.layV04Second.layV04CardText.text = "One item. Arrives on Monday"
    }

    /** LAY-V05: the two lists start scrolled, and the slider sets the clip bounds of the block. */
    private fun setUpClipping(row: ViewsCatLayV05Binding) {
        for (list in listOf(row.layV05PaddingOn, row.layV05PaddingOff)) {
            list.adapter = BlocksAdapter()
            // Half of an item is over the padding at the start: cut in one list, drawn in the other.
            if (!listsScrolled) {
                (list.layoutManager as LinearLayoutManager).scrollToPositionWithOffset(1, -requireContext().dp(28))
            }
        }
        listsScrolled = true

        // The clip bounds need the block's size. What they change waits until the layout pass is over.
        row.layV05Bounds.doOnLayout { block -> block.post { clipBlock(row) } }
        row.layV05BoundsSlider.addOnChangeListener { _, _, _ -> clipBlock(row) }
    }

    private fun clipBlock(row: ViewsCatLayV05Binding) {
        val block = row.layV05Bounds
        if (block.width == 0) return
        val percent = row.layV05BoundsSlider.value.roundToInt()
        // Clip bounds are in the view's own coordinates, so they know no layout direction.
        block.clipBounds = Rect(0, 0, block.width * percent / 100, block.height)
        row.layV05BoundsResult.text = "Drawn: $percent % of the width, from the left"
    }

    /** LAY-V06: the buttons replace the fragment in the container and bring the first one back. */
    private fun setUpFragmentContainer(row: ViewsCatLayV06Binding) {
        fun show() {
            val swapped = childFragmentManager.backStackEntryCount > 0
            row.layV06Swap.isEnabled = !swapped
            row.layV06Back.isEnabled = swapped
            row.layV06Result.text = if (swapped) "In the container: the second fragment" else "In the container: the first fragment"
        }
        show()
        val listener = FragmentManager.OnBackStackChangedListener { show() }
        childFragmentManager.addOnBackStackChangedListener(listener)
        containerListener = listener
        row.layV06Swap.setOnClickListener {
            childFragmentManager.commit {
                setReorderingAllowed(true)
                replace(R.id.lay_v06_container, LayoutSecondFragment())
                addToBackStack(null)
            }
        }
        row.layV06Back.setOnClickListener { childFragmentManager.popBackStack() }
    }

    /** LAY-V08: a drawable in a view's overlay, and a view in its parent's overlay. */
    private fun setUpOverlays(row: ViewsCatLayV08Binding) {
        val dot = AppCompatResources.getDrawable(requireContext(), R.drawable.views_cat_lay_badge)
        row.layV08View.doOnLayout { block ->
            if (dot == null) return@doOnLayout
            val inset = requireContext().dp(8)
            val size = dot.intrinsicWidth
            // An overlay has no layout: the drawable is where its bounds say, in the view's coordinates.
            dot.setBounds(block.width - inset - size, inset, block.width - inset, inset + size)
            block.overlay.clear()
            block.overlay.add(dot)
        }

        fun move(toOverlay: Boolean) {
            val block = row.layV08One
            val group = row.layV08Group
            if (toOverlay && block.parent === group) {
                // The overlay takes the view out of the group. It stays where it was laid out.
                group.overlay.add(block)
            } else if (!toOverlay && block.parent !== group) {
                group.overlay.remove(block)
                group.addView(block, 0)
            }
            row.layV08Result.text = "Children of the group: ${group.childCount}"
        }
        // The block has to be laid out once before it leaves its parent, and a group does not
        // change its children in the middle of a layout pass.
        row.layV08Group.doOnLayout { group -> group.post { move(row.layV08Switch.isChecked) } }
        row.layV08Switch.setOnCheckedChangeListener { _, checked ->
            if (row.layV08Group.isLaidOut) move(checked)
        }
    }

    private companion object {
        const val KEY_TAPS = "lay.transparentTaps"
        const val KEY_STOCK = "lay.stockCollapsed"
        const val KEY_PLACEHOLDER = "lay.inPlaceholder"
        const val KEY_SET = "lay.constraintSetApplied"
        const val KEY_STUB = "lay.stubInflated"
        const val KEY_LISTS = "lay.listsScrolled"

        /** [inPlaceholder] when the placeholder of LAY-V03 is empty. */
        const val NOTHING = -1
        const val STOCK_COLUMN = 2
        const val LAYER_ROTATION = -6f
    }
}

/** Twelve numbered blocks in a row: the items of the two lists of LAY-V05. */
private class BlocksAdapter : RecyclerView.Adapter<BlocksAdapter.Holder>() {

    class Holder(val binding: ViewsCatLayV05ItemBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = 12

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsCatLayV05ItemBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        holder.binding.layV05Item.tone = position
        holder.binding.layV05Item.text = "${position + 1}"
    }
}
