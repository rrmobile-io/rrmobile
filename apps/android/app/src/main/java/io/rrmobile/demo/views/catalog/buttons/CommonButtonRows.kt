package io.rrmobile.demo.views.catalog.buttons

import android.graphics.Rect
import android.os.Bundle
import android.view.TouchDelegate
import android.view.View
import android.view.ViewGroup
import android.widget.Button
import android.widget.ImageButton
import android.widget.TextView
import androidx.annotation.MenuRes
import androidx.appcompat.widget.PopupMenu
import androidx.core.view.ViewCompat
import androidx.core.view.descendants
import com.google.android.material.button.MaterialButton
import com.google.android.material.button.MaterialButtonToggleGroup
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatBtn03Binding
import io.rrmobile.demo.databinding.ViewsCatBtn04Binding
import io.rrmobile.demo.databinding.ViewsCatBtn08Binding
import io.rrmobile.demo.databinding.ViewsCatBtn09Binding
import io.rrmobile.demo.databinding.ViewsCatBtn10Binding
import io.rrmobile.demo.databinding.ViewsCatBtn11Binding
import io.rrmobile.demo.views.ui.dp

/*
 * Rows BTN-01 to BTN-04 and BTN-08 to BTN-11: the common buttons, icon buttons, checkable
 * buttons, button groups, split buttons, toggle groups and touch targets.
 */

/** Adds one to the counter [key] and returns the new count. */
internal fun Bundle.addOne(key: String): Int = (getInt(key) + 1).also { putInt(key, it) }

/**
 * Makes every button and image button inside [row] count its taps in [line], as "Taps: 3". The
 * rows that only show how buttons look use this: BTN-01, BTN-02, BTN-V01 and BTN-V03.
 */
internal fun countTaps(row: ViewGroup, line: TextView, state: Bundle, key: String) {
    fun show() {
        line.text = "Taps: ${state.getInt(key)}"
    }
    show()
    row.descendants.filter { it is Button || it is ImageButton }.forEach { button ->
        button.setOnClickListener {
            state.addOne(key)
            show()
        }
    }
}

/** "Checked: yes, no, yes, no" for the buttons of a row, in their order. */
private fun checkedLine(checked: BooleanArray): String = "Checked: " + checked.joinToString { if (it) "yes" else "no" }

/**
 * Keeps which of [buttons] are checked in [state] under [key] and writes them to [line]. Two of
 * the four start checked. [onChange] is told about each button, at the start and when it changes.
 */
private fun keepChecked(
    buttons: List<MaterialButton>,
    line: TextView,
    state: Bundle,
    key: String,
    onChange: (MaterialButton, Boolean) -> Unit = { _, _ -> },
) {
    val checked = state.getBooleanArray(key) ?: booleanArrayOf(true, false, true, false)
    state.putBooleanArray(key, checked)
    buttons.forEachIndexed { index, button ->
        button.isChecked = checked[index]
        onChange(button, checked[index])
        button.addOnCheckedChangeListener { _, isChecked ->
            checked[index] = isChecked
            onChange(button, isChecked)
            line.text = checkedLine(checked)
        }
    }
    line.text = checkedLine(checked)
}

/** BTN-03: the icon follows the state by itself; the content description is set here. */
internal fun setUpIconToggles(row: ViewsCatBtn03Binding, state: Bundle) {
    val buttons = listOf(row.btn03Standard, row.btn03Filled, row.btn03Tonal, row.btn03Outlined)
    keepChecked(buttons, row.btn03Checked, state, "btn03Checked") { button, isChecked ->
        button.contentDescription = if (isChecked) "Saved" else "Not saved"
    }
}

/** BTN-04: the buttons change color, and with the expressive theme shape, by themselves. */
internal fun setUpToggles(row: ViewsCatBtn04Binding, state: Bundle) {
    val buttons = listOf(row.btn04Filled, row.btn04Elevated, row.btn04Tonal, row.btn04Outlined)
    keepChecked(buttons, row.btn04Checked, state, "btn04Checked")
}

/** BTN-08: a standard group, a connected group with one choice, and two groups with no room. */
internal fun setUpButtonGroups(row: ViewsCatBtn08Binding, state: Bundle) {
    fun showTaps() {
        row.btn08Taps.text = "Taps: ${state.getInt(KEY_GROUP_TAPS)}"
    }
    showTaps()
    listOf(row.btn08Reply, row.btn08Forward).forEach { button ->
        button.setOnClickListener {
            state.addOne(KEY_GROUP_TAPS)
            showTaps()
        }
    }
    row.btn08Star.addOnCheckedChangeListener { button, isChecked ->
        state.putBoolean(KEY_GROUP_STARRED, isChecked)
        button.text = if (isChecked) "Starred" else "Star"
    }
    row.btn08Star.isChecked = state.getBoolean(KEY_GROUP_STARRED)

    // A button group has no single selection of its own: the buttons do not toggle on a click,
    // and a click checks one and unchecks the others.
    val sizes = listOf(row.btn08SizeS, row.btn08SizeM, row.btn08SizeL, row.btn08SizeXl)
    fun select(index: Int) {
        state.putInt(KEY_GROUP_SIZE, index)
        sizes.forEachIndexed { position, button -> button.isChecked = position == index }
        row.btn08Selected.text = "Selected size: ${sizes[index].text}"
    }
    sizes.forEachIndexed { index, button -> button.setOnClickListener { select(index) } }
    select(state.getInt(KEY_GROUP_SIZE, 1))

    // A button that went into the overflow menu is pressed through its menu item.
    fun showLast() {
        row.btn08OverflowTaps.text = "Last pressed: ${state.getString(KEY_GROUP_LAST) ?: "None yet"}"
    }
    showLast()
    listOf(row.btn08OverflowMenu to "menu", row.btn08OverflowWrap to "wrap").forEach { (group, mode) ->
        group.descendants.filterIsInstance<MaterialButton>()
            .filter { it.tag != com.google.android.material.button.MaterialButtonGroup.OVERFLOW_BUTTON_TAG }
            .forEach { button ->
                button.setOnClickListener {
                    state.putString(KEY_GROUP_LAST, "${button.text}, in the $mode group")
                    showLast()
                }
            }
    }
}

/** BTN-09: the leading button acts; the trailing one opens a menu and is checked while it is open. */
internal fun setUpSplitButtons(row: ViewsCatBtn09Binding, state: Bundle) {
    fun show(action: String?) {
        if (action != null) state.putString(KEY_SPLIT_ACTION, action)
        row.btn09Action.text = "Last action: ${state.getString(KEY_SPLIT_ACTION) ?: "None yet"}"
    }
    show(null)
    row.btn09FilledLeading.setOnClickListener { show("Add to bag") }
    row.btn09TonalLeading.setOnClickListener { show("Send") }
    openMenu(row.btn09FilledTrailing, R.menu.views_cat_btn_09_filled, ::show)
    openMenu(row.btn09TonalTrailing, R.menu.views_cat_btn_09_tonal, ::show)
}

/** Makes the trailing button of a split button open [menu] under itself. */
private fun openMenu(trailing: MaterialButton, @MenuRes menu: Int, onAction: (String) -> Unit) {
    // A menu does not come back when the activity is made again, so neither does the check.
    trailing.isSaveEnabled = false
    ViewCompat.setStateDescription(trailing, "Collapsed")
    trailing.setOnClickListener {
        val popup = PopupMenu(trailing.context, trailing)
        popup.inflate(menu)
        popup.setOnMenuItemClickListener { item ->
            onAction(item.title.toString())
            true
        }
        popup.setOnDismissListener {
            trailing.isChecked = false
            ViewCompat.setStateDescription(trailing, "Collapsed")
        }
        trailing.isChecked = true
        ViewCompat.setStateDescription(trailing, "Expanded")
        popup.show()
    }
}

/** BTN-10: one choice, one choice with a check icon, and several choices with icons. */
internal fun setUpToggleGroups(row: ViewsCatBtn10Binding, state: Bundle) {
    val views = listOf(row.btn10Day, row.btn10Week, row.btn10Month)
    val sorts = listOf(row.btn10Newest, row.btn10Price, row.btn10Rating)
    val filters = listOf(row.btn10Sale, row.btn10New, row.btn10InStock)
    val filterIcons = intArrayOf(R.drawable.ic_local_offer, R.drawable.ic_star, R.drawable.ic_store)
    val chosen = state.getBooleanArray(KEY_TOGGLE_FILTERS) ?: booleanArrayOf(true, false, true)
    state.putBooleanArray(KEY_TOGGLE_FILTERS, chosen)

    fun show() {
        val names = filters.filterIndexed { index, _ -> chosen[index] }.joinToString { it.text }.ifEmpty { "none" }
        row.btn10Result.text = "View: ${views[state.getInt(KEY_TOGGLE_VIEW)].text} · " +
            "Sort: ${sorts[state.getInt(KEY_TOGGLE_SORT, 1)].text} · Filters: $names"
        // The chosen button of the second group shows a check; a chosen filter shows a check
        // in place of its own icon.
        sorts.forEach { if (it.isChecked) it.setIconResource(R.drawable.ic_check) else it.icon = null }
        filters.forEachIndexed { index, button ->
            button.setIconResource(if (chosen[index]) R.drawable.ic_check else filterIcons[index])
        }
    }

    fun MaterialButtonToggleGroup.keepChoice(buttons: List<MaterialButton>, key: String, fallback: Int) {
        check(buttons[state.getInt(key, fallback)].id)
        addOnButtonCheckedListener { _, id, isChecked ->
            if (isChecked) {
                state.putInt(key, buttons.indexOfFirst { it.id == id })
                show()
            }
        }
    }
    row.btn10Single.keepChoice(views, KEY_TOGGLE_VIEW, 0)
    row.btn10SingleIcon.keepChoice(sorts, KEY_TOGGLE_SORT, 1)

    filters.forEachIndexed { index, button -> button.isChecked = chosen[index] }
    row.btn10Multi.addOnButtonCheckedListener { _, id, isChecked ->
        chosen[filters.indexOfFirst { it.id == id }] = isChecked
        show()
    }
    show()
}

/**
 * BTN-11: the first icon is 20 dp wide in the layout, and the box around it hands it the
 * touches that land up to 14 dp outside it. The second icon and the chips take their touches
 * themselves.
 */
internal fun setUpTouchTargets(row: ViewsCatBtn11Binding, state: Bundle) {
    fun count(target: View, line: TextView, key: String, room: String) {
        fun show() {
            line.text = "$room in the layout. Taps: ${state.getInt(key)}"
        }
        show()
        target.setOnClickListener {
            state.addOne(key)
            show()
        }
    }
    count(row.btn11Small, row.btn11SmallTaps, "btn11Small", "20 dp")
    count(row.btn11Large, row.btn11LargeTaps, "btn11Large", "48 dp")
    count(row.btn11ChipEnsured, row.btn11ChipEnsuredTaps, "btn11ChipEnsured", "48 dp")
    count(row.btn11ChipExact, row.btn11ChipExactTaps, "btn11ChipExact", "32 dp")

    // The icon moves when the box is laid out again, so the touch area is set after each layout.
    val icon = row.btn11Small
    val extra = icon.context.dp(14)
    row.btn11SmallRoom.addOnLayoutChangeListener { room, _, _, _, _, _, _, _, _ ->
        val area = Rect()
        icon.getHitRect(area)
        area.inset(-extra, -extra)
        room.touchDelegate = TouchDelegate(area, icon)
    }
}

private const val KEY_GROUP_TAPS = "btn08Taps"
private const val KEY_GROUP_STARRED = "btn08Starred"
private const val KEY_GROUP_SIZE = "btn08Size"
private const val KEY_GROUP_LAST = "btn08Last"
private const val KEY_SPLIT_ACTION = "btn09Action"
private const val KEY_TOGGLE_VIEW = "btn10View"
private const val KEY_TOGGLE_SORT = "btn10Sort"
private const val KEY_TOGGLE_FILTERS = "btn10Filters"
