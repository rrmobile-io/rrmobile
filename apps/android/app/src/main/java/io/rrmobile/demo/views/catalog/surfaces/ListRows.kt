package io.rrmobile.demo.views.catalog.surfaces

import android.os.Bundle
import android.view.Gravity
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.TextView
import androidx.annotation.LayoutRes
import com.google.android.material.listitem.ListItemCardView
import com.google.android.material.listitem.ListItemLayout
import com.google.android.material.listitem.RevealableListItem
import com.google.android.material.listitem.SwipeableListItem
import io.rrmobile.demo.databinding.ViewsCatSrf03Binding
import io.rrmobile.demo.databinding.ViewsCatSrf04Binding
import io.rrmobile.demo.databinding.ViewsCatSrfV02Binding
import io.rrmobile.demo.databinding.ViewsCatSrfV05Binding
import io.rrmobile.demo.shop.data.DemoImages
import io.rrmobile.demo.shop.data.ShopAccount
import io.rrmobile.demo.views.ui.loadImage

/*
 * Rows SRF-03, SRF-04, SRF-V02 and SRF-V05: list rows, from Material's ListItemLayout to the
 * platform's own row layouts.
 */

/**
 * SRF-03: one row counts its taps, and two rows are toggled by a tap anywhere on them: the
 * switch and the checkbox inside only show the row's state.
 */
internal fun setUpListItems(row: ViewsCatSrf03Binding, state: Bundle) {
    fun show() {
        row.srf03ClickableTaps.text = "Taps: ${state.getInt(KEY_ITEM_TAPS)}"
        val notify = state.getBoolean(KEY_ITEM_NOTIFY, true)
        row.srf03Switch.isChecked = notify
        row.srf03SwitchControl.isChecked = notify
        val gift = state.getBoolean(KEY_ITEM_GIFT)
        row.srf03Checkbox.isChecked = gift
        row.srf03CheckboxControl.isChecked = gift
    }
    row.srf03Clickable.setOnClickListener {
        state.addOne(KEY_ITEM_TAPS)
        show()
    }
    row.srf03Switch.setOnClickListener {
        state.putBoolean(KEY_ITEM_NOTIFY, !state.getBoolean(KEY_ITEM_NOTIFY, true))
        show()
    }
    row.srf03Checkbox.setOnClickListener {
        state.putBoolean(KEY_ITEM_GIFT, !state.getBoolean(KEY_ITEM_GIFT))
        show()
    }
    show()
    row.srf03Avatar.loadImage(DemoImages.url(ShopAccount.customer.avatarSlot))
}

/**
 * SRF-04: each row is told its place in the group, which gives the first and the last their
 * rounder outer corners. The chosen row is checked, and a checked row has a shape of its own.
 */
internal fun setUpSegmentedList(row: ViewsCatSrf04Binding, state: Bundle) {
    val items = listOf(row.srf04Item0, row.srf04Item1, row.srf04Item2, row.srf04Item3)
    val cards = listOf(row.srf04Card0, row.srf04Card1, row.srf04Card2, row.srf04Card3)
    val names = listOf("Standard delivery", "Express delivery", "Pick up in store", "Parcel locker")
    items.forEachIndexed { index, item -> item.updateAppearance(index, items.size) }
    fun select(index: Int) {
        state.putInt(KEY_SEGMENT, index)
        cards.forEachIndexed { position, card -> card.isChecked = position == index }
        row.srf04Selected.text = "Selected: ${names[index]}"
    }
    cards.forEachIndexed { index, card -> card.setOnClickListener { select(index) } }
    select(state.getInt(KEY_SEGMENT))
}

/**
 * SRF-V02: the buttons behind each row say what was pressed and close the row again. A swipe
 * all the way, in the two modes that allow it, counts as a press of the last button.
 */
internal fun setUpSwipeRows(row: ViewsCatSrfV02Binding, state: Bundle) {
    fun show(action: String?) {
        if (action != null) state.putString(KEY_SWIPE_ACTION, action)
        row.srfV02Action.text = "Last action: ${state.getString(KEY_SWIPE_ACTION) ?: "None yet"}"
    }
    show(null)

    fun setUp(item: ListItemLayout, card: ListItemCardView, save: View, delete: View, mode: String) {
        fun close() = item.setSwipeState(SwipeableListItem.STATE_CLOSED, Gravity.END)
        save.setOnClickListener {
            show("Save, in the $mode row")
            close()
        }
        delete.setOnClickListener {
            show("Delete, in the $mode row")
            close()
        }
        card.addSwipeCallback(object : ListItemCardView.SwipeCallback() {
            override fun onSwipe(swipeOffset: Int) = Unit

            override fun <T> onSwipeStateChanged(newState: Int, revealed: T, gravity: Int) where T : View, T : RevealableListItem {
                if (newState == SwipeableListItem.STATE_SWIPE_PRIMARY_ACTION) {
                    show("Delete, by a full swipe of the $mode row")
                    close()
                }
            }
        })
    }
    setUp(row.srfV02Disabled, row.srfV02DisabledCard, row.srfV02DisabledSave, row.srfV02DisabledDelete, "disabled")
    setUp(row.srfV02Indirect, row.srfV02IndirectCard, row.srfV02IndirectSave, row.srfV02IndirectDelete, "indirect")
    setUp(row.srfV02Direct, row.srfV02DirectCard, row.srfV02DirectSave, row.srfV02DirectDelete, "direct")
}

/**
 * SRF-V05: puts one row from the platform's own layouts in each box, the way an adapter of an
 * old ListView inflates them. Their texts have the platform's IDs, android.R.id.text1 and
 * text2, so they are found by ID and not through the binding. The third row is activated by a
 * tap, as the chosen row of a ListView is.
 */
internal fun setUpPlatformRows(row: ViewsCatSrfV05Binding, state: Bundle) {
    fun ViewGroup.platformRow(@LayoutRes layout: Int, first: String, second: String? = null): View {
        val item = LayoutInflater.from(context).inflate(layout, this, false)
        fun line(id: Int, text: String) = item.findViewById<TextView>(id).let { line ->
            line.text = text
            // Left alone, these English texts would stay at the left in a right-to-left layout.
            line.textAlignment = View.TEXT_ALIGNMENT_VIEW_START
        }
        line(android.R.id.text1, first)
        if (second != null) line(android.R.id.text2, second)
        addView(item)
        return item
    }
    row.srfV05Item1.platformRow(android.R.layout.simple_list_item_1, "Order RR-10482")
    row.srfV05Item2.platformRow(android.R.layout.simple_list_item_2, "Order RR-10482", "2 items · Delivered")
    val activated = row.srfV05Activated.platformRow(android.R.layout.simple_list_item_activated_1, "Find a store")
    row.srfV05TwoLine.platformRow(android.R.layout.two_line_list_item, "Order RR-10311", "1 item · Returned")

    fun show() {
        val isActivated = state.getBoolean(KEY_ACTIVATED)
        activated.isActivated = isActivated
        row.srfV05Result.text = if (isActivated) "Activated: yes" else "Activated: no"
    }
    activated.setOnClickListener {
        state.putBoolean(KEY_ACTIVATED, !state.getBoolean(KEY_ACTIVATED))
        show()
    }
    show()
}

private const val KEY_ITEM_TAPS = "srf03Taps"
private const val KEY_ITEM_NOTIFY = "srf03Notify"
private const val KEY_ITEM_GIFT = "srf03Gift"
private const val KEY_SEGMENT = "srf04Selected"
private const val KEY_SWIPE_ACTION = "srfV02Action"
private const val KEY_ACTIVATED = "srfV05Activated"
