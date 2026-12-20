package io.rrmobile.demo.views.catalog.text

import android.os.Bundle
import android.view.ActionMode
import android.view.Menu
import android.view.MenuItem
import android.view.View
import android.widget.CheckedTextView
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatTxt08Binding
import io.rrmobile.demo.databinding.ViewsCatTxt09Binding
import io.rrmobile.demo.databinding.ViewsCatTxtBinding
import io.rrmobile.demo.databinding.ViewsCatTxtV02Binding
import io.rrmobile.demo.views.catalog.components.SectionFragment
import kotlin.math.max
import kotlin.math.min

/**
 * Catalog section TXT of the Views catalog: every way a TextView shows text. Rows TXT-01 to
 * TXT-12 show what the same rows of the Compose catalog show, with a TextView in the same
 * state. Rows TXT-V01 to TXT-V06 show what only Views have: compound drawables, checked text,
 * clocks, a text switcher, transformation methods and text that scrolls inside its view.
 *
 * The texts are written in the layouts, views_cat_txt_01.xml and so on. The code here sets what
 * a layout cannot say and makes the controls work:
 * - spans and links (TXT-04 to TXT-06) in Spans.kt,
 * - typefaces and decoration set in code (TXT-10, TXT-12) in Typography.kt,
 * - clocks, chronometers and text switchers (TXT-V03, TXT-V04) in Clocks.kt,
 * - transformation methods and scrolling text (TXT-V05, TXT-V06) in Transformations.kt,
 * - selection, the marquee and checked text (TXT-08, TXT-09, TXT-V02) below.
 */
class TextSectionFragment : SectionFragment(title = "Text", route = "text", content = R.layout.views_cat_txt) {

    private var parts: List<TextPart> = emptyList()
    private var column: View? = null

    // What the parts saved when the view was last destroyed, for a view that is made again
    // while the fragment lives on.
    private var kept: Bundle? = null

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatTxtBinding.bind(content)
        val state = savedInstanceState ?: kept
        column = content
        parts = listOf(
            SpanTexts(binding),
            Links(binding.txt05),
            Selection(binding.txt08),
            Marquee(binding.txt09),
            Typography(binding),
            CheckedTexts(binding.txtV02),
            Clocks(binding.txtV03, state),
            Switchers(binding.txtV04, state),
            Transformations(binding.txtV05),
            ScrollingTexts(binding.txtV06, state),
        )
    }

    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        // Switches and checked texts have their state back now.
        parts.forEach { it.restored() }
    }

    override fun onPause() {
        // A text that was selected keeps the focus. When the activity is made again the focus
        // would go back to it and the page would scroll there. The column takes it instead.
        column?.requestFocus()
        super.onPause()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        if (parts.isEmpty()) kept?.let(outState::putAll) else parts.forEach { it.save(outState) }
    }

    override fun onDestroyView() {
        kept = Bundle().also { bundle -> parts.forEach { it.save(bundle) } }
        parts.forEach { it.destroy() }
        parts = emptyList()
        column = null
        super.onDestroyView()
    }
}

/**
 * The code behind a few rows of the section. It is made when the section's view is made and
 * thrown away with it, so it may hold views.
 */
internal interface TextPart {
    /** Writes what the views do not keep themselves when the activity is made again. */
    fun save(state: Bundle) = Unit

    /** The views have the state back that they keep themselves: a switch, a checked text. */
    fun restored() = Unit

    /** The section's view is going away. */
    fun destroy() = Unit
}

/**
 * TXT-08: the paragraph gets an entry of the app, "Add to notes", in the toolbar that floats
 * over a selection. The entry writes the selected words into the line below.
 */
private class Selection(row: ViewsCatTxt08Binding) : TextPart {

    init {
        val paragraph = row.txt08Paragraph
        paragraph.customSelectionActionModeCallback = object : ActionMode.Callback {
            override fun onCreateActionMode(mode: ActionMode, menu: Menu): Boolean {
                menu.add(Menu.NONE, R.id.txt_08_add_to_notes, Menu.NONE, "Add to notes")
                return true
            }

            override fun onPrepareActionMode(mode: ActionMode, menu: Menu): Boolean = false

            override fun onActionItemClicked(mode: ActionMode, item: MenuItem): Boolean {
                if (item.itemId != R.id.txt_08_add_to_notes) return false
                val start = max(0, min(paragraph.selectionStart, paragraph.selectionEnd))
                val end = max(0, max(paragraph.selectionStart, paragraph.selectionEnd))
                row.txt08Result.text = "Added to notes: ${paragraph.text.subSequence(start, end)}"
                mode.finish()
                return true
            }

            override fun onDestroyActionMode(mode: ActionMode) = Unit
        }
    }
}

/** TXT-09: a marquee runs while its view is selected, so the switch selects the view. */
private class Marquee(private val row: ViewsCatTxt09Binding) : TextPart {

    init {
        row.txt09Running.setOnCheckedChangeListener { _, running -> row.txt09Marquee.isSelected = running }
    }

    override fun restored() {
        row.txt09Marquee.isSelected = row.txt09Running.isChecked
    }
}

/**
 * TXT-V02: a CheckedTextView draws its check mark but does not change it on a tap, so a tap
 * toggles it here. The line below names the checked ones.
 */
private class CheckedTexts(private val row: ViewsCatTxtV02Binding) : TextPart {

    private val all: List<CheckedTextView> =
        listOf(row.txtV02Platform, row.txtV02Appcompat, row.txtV02Tinted, row.txtV02Disabled)

    init {
        all.forEach { view ->
            view.setOnClickListener {
                view.toggle()
                showResult()
            }
        }
    }

    override fun restored() = showResult()

    private fun showResult() {
        val checked = all.filter { it.isChecked }.joinToString { it.text }
        row.txtV02Result.text = if (checked.isEmpty()) "Checked: nothing" else "Checked: $checked"
    }
}
