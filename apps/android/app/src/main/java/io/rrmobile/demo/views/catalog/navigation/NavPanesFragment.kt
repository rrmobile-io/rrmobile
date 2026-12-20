package io.rrmobile.demo.views.catalog.navigation

import android.os.Bundle
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import androidx.activity.OnBackPressedCallback
import androidx.core.view.isVisible
import androidx.core.view.updateLayoutParams
import androidx.recyclerview.widget.RecyclerView
import androidx.slidingpanelayout.widget.SlidingPaneLayout
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatNav18OrderBinding
import io.rrmobile.demo.databinding.ViewsCatNav18ScreenBinding
import io.rrmobile.demo.views.catalog.components.DemoScreenFragment
import io.rrmobile.demo.views.catalog.components.choices
import io.rrmobile.demo.views.ui.dp

private class Order(val number: Int, val item: String, val state: String)

private val Orders = listOf(
    Order(number = 1041, item = "Linen shirt", state = "Delivered"),
    Order(number = 1042, item = "Wool coat", state = "On its way"),
    Order(number = 1043, item = "Leather belt", state = "Packed"),
    Order(number = 1044, item = "Silk scarf", state = "Delivered"),
    Order(number = 1045, item = "Cotton trousers", state = "Returned"),
    Order(number = 1046, item = "Canvas bag", state = "Delivered"),
)

/**
 * NAV-18, on a screen of its own: two SlidingPaneLayouts, a list with its detail and a main pane
 * with a narrower supporting pane. A SlidingPaneLayout shows its two panes side by side when
 * their widths fit, and one over the other when they do not: a phone has room for one, so a
 * switch narrows the panes until two fit, as on a tablet.
 */
class NavPanesFragment : DemoScreenFragment(
    title = "Sliding panes",
    route = "navigation/pane-scaffolds",
    content = R.layout.views_cat_nav_18_screen,
) {

    private var kind = 0
    private var twoPanes = false

    /** The number of the order the detail pane shows, or 0. */
    private var chosen = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState?.let {
            kind = it.getInt(KEY_KIND)
            twoPanes = it.getBoolean(KEY_TWO_PANES)
            chosen = it.getInt(KEY_CHOSEN)
        }
    }

    override fun onDemoCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatNav18ScreenBinding.bind(content)
        stopWindowInsets(content)
        val listDetail = binding.nav18ListDetail
        val supporting = binding.nav18Supporting
        fun front(): SlidingPaneLayout = if (kind == 0) listDetail else supporting

        // Back closes the pane that lies over the other one, as long as there is one.
        val back = object : OnBackPressedCallback(false) {
            override fun handleOnBackPressed() {
                front().closePane()
            }
        }
        requireActivity().onBackPressedDispatcher.addCallback(viewLifecycleOwner, back)

        // What depends on whether the panes share the width or overlap, which the layout decides.
        fun refresh() {
            binding.nav18Back.isVisible = listDetail.isSlideable
            binding.nav18Forward.isVisible = supporting.isSlideable
            binding.nav18SupportingBack.isVisible = supporting.isSlideable
            back.isEnabled = front().isSlideable && front().isOpen
        }
        val onSlide = object : SlidingPaneLayout.SimplePanelSlideListener() {
            override fun onPanelOpened(panel: View) = refresh()
            override fun onPanelClosed(panel: View) = refresh()
        }
        for (panes in listOf(listDetail, supporting)) {
            panes.addPanelSlideListener(onSlide)
            panes.addOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ -> panes.post { if (view != null) refresh() } }
        }

        val adapter = OrdersAdapter(
            chosen = { chosen },
            onChoose = { order ->
                chosen = order.number
                showOrder(binding)
                listDetail.openPane()
            },
        )
        binding.nav18ListPane.adapter = adapter
        showOrder(binding)
        binding.nav18Back.setOnClickListener { listDetail.closePane() }
        binding.nav18Forward.setOnClickListener { supporting.openPane() }
        binding.nav18SupportingBack.setOnClickListener { supporting.closePane() }

        binding.nav18Kind.choices(selected = kind) {
            kind = it
            listDetail.isVisible = it == 0
            supporting.isVisible = it == 1
            refresh()
        }
        binding.nav18TwoPanes.isChecked = twoPanes
        applyWidths(binding)
        binding.nav18TwoPanes.setOnCheckedChangeListener { _, checked ->
            twoPanes = checked
            applyWidths(binding)
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(KEY_KIND, kind)
        outState.putBoolean(KEY_TWO_PANES, twoPanes)
        outState.putInt(KEY_CHOSEN, chosen)
    }

    /** Wide panes overlap on a phone; narrow ones fit side by side. On a tablet both do. */
    private fun applyWidths(binding: ViewsCatNav18ScreenBinding) {
        fun View.setWidth(wide: Int, narrow: Int) =
            measuredPane().updateLayoutParams { width = context.dp(if (twoPanes) narrow else wide) }
        binding.nav18ListPane.setWidth(wide = 280, narrow = 150)
        binding.nav18DetailPane.setWidth(wide = 300, narrow = 180)
        binding.nav18MainPane.setWidth(wide = 300, narrow = 180)
        binding.nav18SupportingPane.setWidth(wide = 240, narrow = 150)
    }

    /**
     * The view whose width a SlidingPaneLayout reads for this pane. It puts its second pane in
     * a wrapper of its own, which stops touches from reaching the pane below; the wrapper then
     * has the width, and the pane fills it.
     */
    private fun View.measuredPane(): View {
        val parent = parent as View
        if (parent is SlidingPaneLayout) return this
        updateLayoutParams { width = ViewGroup.LayoutParams.MATCH_PARENT }
        return parent
    }

    private fun showOrder(binding: ViewsCatNav18ScreenBinding) {
        val order = Orders.firstOrNull { it.number == chosen }
        binding.nav18DetailTitle.text = if (order == null) "No order chosen" else "Order ${order.number}"
        binding.nav18DetailItem.text = order?.item ?: "Choose an order from the list."
        binding.nav18DetailState.text = order?.state
        binding.nav18DetailState.isVisible = order != null
        binding.nav18ListPane.adapter?.notifyDataSetChanged()
    }

    private class OrdersAdapter(
        private val chosen: () -> Int,
        private val onChoose: (Order) -> Unit,
    ) : RecyclerView.Adapter<OrdersAdapter.Holder>() {

        class Holder(val binding: ViewsCatNav18OrderBinding) : RecyclerView.ViewHolder(binding.root)

        override fun getItemCount(): Int = Orders.size

        override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
            Holder(ViewsCatNav18OrderBinding.inflate(LayoutInflater.from(parent.context), parent, false))

        override fun onBindViewHolder(holder: Holder, position: Int) {
            val order = Orders[position]
            holder.binding.nav18OrderNumber.text = "Order ${order.number}"
            holder.binding.nav18OrderItem.text = order.item
            holder.binding.root.isActivated = order.number == chosen()
            holder.binding.root.setOnClickListener { onChoose(order) }
        }
    }

    private companion object {
        const val KEY_KIND = "kind"
        const val KEY_TWO_PANES = "twoPanes"
        const val KEY_CHOSEN = "chosen"
    }
}
