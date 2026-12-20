package io.rrmobile.demo.views.catalog.buttons

import android.os.Bundle
import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.activity.OnBackPressedCallback
import androidx.core.view.ViewCompat
import androidx.core.view.isVisible
import androidx.fragment.app.Fragment
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatBtn05Binding
import io.rrmobile.demo.databinding.ViewsCatBtn06Binding
import io.rrmobile.demo.databinding.ViewsCatBtn07Binding
import io.rrmobile.demo.databinding.ViewsCatBtnOrderRowBinding
import io.rrmobile.demo.databinding.ViewsCatBtnV04Binding

/*
 * Rows BTN-05 to BTN-07 and BTN-V04: the floating action buttons. Each floats over a short list
 * of orders in a frame, the way it floats over a screen.
 */

/** The list under the floating buttons: twelve made-up orders. */
private class OrdersAdapter : RecyclerView.Adapter<OrdersAdapter.Holder>() {

    class Holder(val binding: ViewsCatBtnOrderRowBinding) : RecyclerView.ViewHolder(binding.root)

    override fun getItemCount(): Int = 12

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): Holder =
        Holder(ViewsCatBtnOrderRowBinding.inflate(LayoutInflater.from(parent.context), parent, false))

    override fun onBindViewHolder(holder: Holder, position: Int) {
        holder.binding.btnOrder.text = "Order RR-${10400 + position}"
    }
}

/** Whether the list shows its first row, or has not been laid out yet. */
private fun RecyclerView.isAtTop(): Boolean = (layoutManager as LinearLayoutManager).findFirstVisibleItemPosition() <= 0

/** BTN-05: the four sizes over the list and the three other colors under it count their taps. */
internal fun setUpFloatingButtons(row: ViewsCatBtn05Binding, state: Bundle) {
    row.btn05List.adapter = OrdersAdapter()
    countTaps(row.root, row.btn05Taps, state, "btn05Taps")
}

/** BTN-06: the button is extended while the list shows its first row, and shrunk otherwise. */
internal fun setUpExtendedButton(row: ViewsCatBtn06Binding) {
    row.btn06List.adapter = OrdersAdapter()
    // A list also reports a scroll of nothing after each layout, so this runs once at the start
    // and once more after the list has taken back the place it was scrolled to.
    row.btn06List.addOnScrollListener(object : RecyclerView.OnScrollListener() {
        override fun onScrolled(list: RecyclerView, dx: Int, dy: Int) {
            val atTop = list.isAtTop()
            if (atTop) row.btn06Animated.extend() else row.btn06Animated.shrink()
            row.btn06State.text = if (atTop) "Expanded" else "Collapsed"
        }
    })
}

/**
 * BTN-07: a menu of floating buttons. The round button opens a column of actions over a scrim
 * and turns into a close button; an action, the scrim or Back closes the menu. While the list
 * is scrolled to its middle, the round button hides.
 */
internal fun Fragment.setUpFabMenu(row: ViewsCatBtn07Binding, state: Bundle) {
    val list = row.btn07List
    val toggle = row.btn07Toggle
    val actions = listOf(row.btn07Reply, row.btn07Share, row.btn07Save)
    list.adapter = OrdersAdapter()

    fun show(animate: Boolean) {
        val open = state.getBoolean(KEY_MENU_OPEN)
        row.btn07Scrim.isVisible = open
        actions.forEach { action ->
            when {
                !animate -> action.isVisible = open
                open -> action.show()
                else -> action.hide()
            }
        }
        toggle.setImageResource(if (open) R.drawable.ic_close else R.drawable.ic_add)
        ViewCompat.setStateDescription(toggle, if (open) "Expanded" else "Collapsed")
        row.btn07Action.text = "Last action: ${state.getString(KEY_MENU_ACTION) ?: "None yet"}"
    }

    // Back closes the menu while it is open, and leaves the section otherwise.
    val back = object : OnBackPressedCallback(state.getBoolean(KEY_MENU_OPEN)) {
        override fun handleOnBackPressed() {
            isEnabled = false
            state.putBoolean(KEY_MENU_OPEN, false)
            show(animate = true)
        }
    }
    requireActivity().onBackPressedDispatcher.addCallback(viewLifecycleOwner, back)

    fun setOpen(open: Boolean) {
        state.putBoolean(KEY_MENU_OPEN, open)
        back.isEnabled = open
        show(animate = true)
    }

    toggle.setOnClickListener { setOpen(!state.getBoolean(KEY_MENU_OPEN)) }
    row.btn07Scrim.setOnClickListener { setOpen(false) }
    actions.forEach { action ->
        action.setOnClickListener {
            state.putString(KEY_MENU_ACTION, action.text.toString())
            setOpen(false)
        }
    }
    list.addOnScrollListener(object : RecyclerView.OnScrollListener() {
        override fun onScrolled(list: RecyclerView, dx: Int, dy: Int) {
            val atAnEnd = list.isAtTop() || !list.canScrollVertically(1)
            if (atAnEnd || state.getBoolean(KEY_MENU_OPEN)) toggle.show() else toggle.hide()
        }
    })
    show(animate = false)
}

/**
 * BTN-V04: the button turns into the card when it is told that it is expanded, and back when
 * it is told that it is not. The behaviors in the layout do the rest.
 */
internal fun Fragment.setUpTransformation(row: ViewsCatBtnV04Binding, state: Bundle) {
    val fab = row.btnV04Fab
    val back = object : OnBackPressedCallback(false) {
        override fun handleOnBackPressed() {
            fab.isExpanded = false
            isEnabled = false
        }
    }
    fun setExpanded(expanded: Boolean) {
        state.putBoolean(KEY_CARD_OPEN, expanded)
        fab.isExpanded = expanded
        back.isEnabled = expanded
    }
    fun show() {
        row.btnV04Action.text = "Last action: ${state.getString(KEY_CARD_ACTION) ?: "None yet"}"
    }
    requireActivity().onBackPressedDispatcher.addCallback(viewLifecycleOwner, back)
    fab.setOnClickListener { setExpanded(true) }
    row.btnV04Scrim.setOnClickListener { setExpanded(false) }
    listOf(row.btnV04Reply, row.btnV04Share, row.btnV04Save).forEach { action ->
        action.setOnClickListener {
            state.putString(KEY_CARD_ACTION, action.text.toString())
            show()
            setExpanded(false)
        }
    }
    show()
    setExpanded(state.getBoolean(KEY_CARD_OPEN))
}

private const val KEY_MENU_OPEN = "btn07Open"
private const val KEY_MENU_ACTION = "btn07Action"
private const val KEY_CARD_OPEN = "btnV04Open"
private const val KEY_CARD_ACTION = "btnV04Action"
